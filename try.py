from __future__ import annotations

import argparse
import json
import os
import ssl
import subprocess
import sys
import time
from datetime import date, datetime
from pathlib import Path
from typing import Any
from urllib.parse import urlencode
from urllib.error import URLError
from urllib.request import Request, urlopen


ENV_PATH = Path(".env")
DEFAULT_RESOURCE_ID = "9ef84268-d588-465a-a308-a864a43d0070"
API_BASE_PREFIX = "https://api.data.gov.in/resource/"


def load_env_file(path: Path) -> None:
    if not path.exists():
        return

    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        os.environ.setdefault(key.strip(), value.strip().strip("'").strip('"'))


def format_arrival_date(value: date) -> str:
    return value.strftime("%d/%m/%Y")


def build_url(
    *,
    resource_id: str,
    api_key: str,
    state: str | None,
    district: str | None,
    arrival_date: str | None,
    commodity: str | None,
    limit: int,
) -> str:
    query: dict[str, str] = {
        "api-key": api_key,
        "format": "json",
        "limit": str(limit),
    }
    if state:
        query["filters[State]"] = state
    if district:
        query["filters[District]"] = district
    if arrival_date:
        query["filters[Arrival_Date]"] = arrival_date
    if commodity:
        query["filters[Commodity]"] = commodity
    return f"{API_BASE_PREFIX}{resource_id}?{urlencode(query)}"


def fetch_mandi_data(url: str) -> dict[str, Any]:
    request = Request(url, headers={"accept": "application/json"})
    with urlopen(request, timeout=30) as response:
        return json.loads(response.read().decode("utf-8"))


def fetch_with_retries(url: str, retries: int, retry_delay: float) -> dict[str, Any]:
    last_error: Exception | None = None

    for attempt in range(1, retries + 1):
        try:
            return fetch_mandi_data(url)
        except (URLError, ssl.SSLError, TimeoutError, ConnectionResetError) as error:
            last_error = error
            if attempt == retries:
                break
            print(
                f"Attempt {attempt} failed: {error}. Retrying in {retry_delay:.0f}s...",
                file=sys.stderr,
            )
            time.sleep(retry_delay)

    if last_error is not None:
        print(
            "Python request path failed. Trying curl fallback...",
            file=sys.stderr,
        )
        return fetch_with_curl(url, retries=retries, retry_delay=retry_delay)

    raise RuntimeError("Request failed without a captured error.")


def fetch_with_curl(url: str, retries: int, retry_delay: float) -> dict[str, Any]:
    command = [
        "curl",
        "--silent",
        "--show-error",
        "--location",
        "--retry",
        str(max(1, retries)),
        "--retry-all-errors",
        "--retry-delay",
        str(max(1, int(retry_delay))),
        "--connect-timeout",
        "30",
        "--header",
        "accept: application/json",
        url,
    ]
    completed = subprocess.run(
        command,
        check=True,
        capture_output=True,
        text=True,
    )
    return json.loads(completed.stdout)


def print_summary(payload: dict[str, Any]) -> None:
    records = payload.get("records", [])
    print(f"Total records: {len(records)}")
    if not records:
        return

    sample = records[0]
    known_market_keys = {
        "Commodity",
        "Market",
        "Variety",
        "Arrival_Date",
        "Min_Price",
        "Modal_Price",
        "Max_Price",
    }

    if not known_market_keys.intersection(sample):
        print()
        print("Sample record keys:")
        print(", ".join(sorted(sample.keys())))
        print()
        print("Sample records:")
        for index, record in enumerate(records[:3], start=1):
            print(f"{index:>2}. {json.dumps(record, ensure_ascii=False)}")
        return

    print()
    print("Top records:")
    for index, record in enumerate(records[:10], start=1):
        commodity = record.get("Commodity", "Unknown")
        market = record.get("Market", "Unknown market")
        variety = record.get("Variety", "Unknown variety")
        modal = record.get("Modal_Price", "-")
        minimum = record.get("Min_Price", "-")
        maximum = record.get("Max_Price", "-")
        arrival_date = record.get("Arrival_Date", "-")
        print(
            f"{index:>2}. {commodity} | {market} | {variety} | "
            f"date {arrival_date} | min {minimum} | modal {modal} | max {maximum}"
        )


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Quick mandi API tester for data.gov.in",
    )
    parser.add_argument("--state", default="Maharashtra")
    parser.add_argument("--district", default="Palghar")
    parser.add_argument(
        "--date",
        dest="arrival_date",
        default=date.today().isoformat(),
        help="Use YYYY-MM-DD. Default is today.",
    )
    parser.add_argument("--commodity", default=None)
    parser.add_argument("--limit", type=int, default=10)
    parser.add_argument(
        "--no-filters",
        action="store_true",
        help="Call the endpoint without state, district, or date filters.",
    )
    parser.add_argument(
        "--resource-id",
        default=os.environ.get("DATA_GOV_RESOURCE_ID", DEFAULT_RESOURCE_ID),
    )
    parser.add_argument("--retries", type=int, default=3)
    parser.add_argument("--retry-delay", type=float, default=1.0)
    parser.add_argument(
        "--raw",
        action="store_true",
        help="Print the full JSON payload instead of the compact summary.",
    )
    return parser.parse_args()


def main() -> int:
    load_env_file(ENV_PATH)
    args = parse_args()

    api_key = os.environ.get("DATA_GOV_API_KEY", "").strip()
    if not api_key:
        print("Missing DATA_GOV_API_KEY in .env", file=sys.stderr)
        return 1

    try:
        selected_date = datetime.strptime(args.arrival_date, "%Y-%m-%d").date()
    except ValueError:
        print("Date must be in YYYY-MM-DD format.", file=sys.stderr)
        return 1

    filter_state = None if args.no_filters else args.state
    filter_district = None if args.no_filters else args.district
    filter_date = None if args.no_filters else format_arrival_date(selected_date)

    url = build_url(
        resource_id=args.resource_id,
        api_key=api_key,
        state=filter_state,
        district=filter_district,
        arrival_date=filter_date,
        commodity=args.commodity,
        limit=max(1, args.limit),
    )

    if args.no_filters:
        print("Requesting data without filters")
    else:
        print(f"Requesting mandi data for {args.state} / {args.district}")
    print(f"Resource ID: {args.resource_id}")
    if not args.no_filters:
        print(f"Arrival date: {format_arrival_date(selected_date)}")
    if args.commodity:
        print(f"Commodity: {args.commodity}")
    print()
    print(url)
    print()

    try:
        payload = fetch_with_retries(
            url,
            retries=max(1, args.retries),
            retry_delay=max(0.5, args.retry_delay),
        )
    except Exception as error:
        print(f"Request failed: {error}", file=sys.stderr)
        return 1

    if args.raw:
        print(json.dumps(payload, indent=2, ensure_ascii=False))
    else:
        print_summary(payload)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
