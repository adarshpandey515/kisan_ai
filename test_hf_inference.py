#!/usr/bin/env python3
"""
Test script for Hugging Face crop disease detection API
Tests the new endpoint: https://router.huggingface.co/hf-inference/models/wambugu71/crop_leaf_diseases_vit
"""

import os
import sys
import requests
import json
from pathlib import Path
from dotenv import load_dotenv

# Load .env variables
load_dotenv()

HF_TOKEN = os.getenv('HF_TOKEN', '').strip()
if not HF_TOKEN:
    print("ERROR: HF_TOKEN not found in .env file")
    sys.exit(1)

# New endpoint
HF_API_URL = "https://router.huggingface.co/hf-inference/models/wambugu71/crop_leaf_diseases_vit"

def test_with_image(image_path):
    """Test inference with an image file"""
    print(f"\n📸 Testing with image: {image_path}")
    
    if not Path(image_path).exists():
        print(f"❌ Image not found: {image_path}")
        return False
    
    try:
        with open(image_path, 'rb') as img_file:
            image_data = img_file.read()
        
        print(f"📤 Image size: {len(image_data)} bytes")
        
        # Send request with binary image data
        headers = {
            'Authorization': f'Bearer {HF_TOKEN}',
            'Content-Type': 'image/jpeg',
        }
        
        print(f"🚀 Sending request to: {HF_API_URL}")
        response = requests.post(
            HF_API_URL,
            headers=headers,
            data=image_data,
            timeout=30
        )
        
        print(f"📊 Response Status: {response.status_code}")
        print(f"📋 Response Headers: {response.headers}")
        
        if response.status_code == 200:
            result = response.json()
            print(f"\n✅ SUCCESS! Results:")
            print(json.dumps(result, indent=2))
            return True
        else:
            print(f"\n❌ Error: {response.status_code}")
            print(f"Response: {response.text}")
            return False
            
    except Exception as e:
        print(f"❌ Exception: {e}")
        return False

def test_alternative_formats():
    """Test with binary image data (like curl does)"""
    print("\n\n=== Testing Alternative: Binary Image Format (like curl) ===")
    
    try:
        # Create a minimal valid JPEG
        test_jpeg = bytes([
            0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01, 
            0x01, 0x00, 0x00, 0x01, 0x00, 0x01, 0x00, 0x00, 0xFF, 0xDB, 0x00, 0x43, 
            0x00, 0x08, 0x06, 0x06, 0x07, 0x06, 0x05, 0x08, 0x07, 0x07, 0x07, 0x09, 
            0x09, 0x08, 0x0A, 0x0C, 0x14, 0x0D, 0x0C, 0x0B, 0x0B, 0x0C, 0x19, 0x12, 
            0x13, 0x0F, 0x14, 0x1D, 0x1A, 0x1F, 0x1E, 0x1D, 0x1A, 0x1C, 0x1C, 0x20,
            0x24, 0x2E, 0x27, 0x20, 0x22, 0x2C, 0x23, 0x1C, 0x1C, 0x28, 0x37, 0x29,
            0x2C, 0x30, 0x31, 0x34, 0x34, 0x34, 0x1F, 0x27, 0x39, 0x3D, 0x38, 0x32,
            0x3C, 0x2E, 0x33, 0x34, 0x32, 0xFF, 0xC0, 0x00, 0x0B, 0x08, 0x00, 0x01,
            0x00, 0x01, 0x01, 0x01, 0x11, 0x00, 0xFF, 0xC4, 0x00, 0x1F, 0x00, 0x00,
            0x01, 0x05, 0x01, 0x01, 0x01, 0x01, 0x01, 0x01, 0x00, 0x00, 0x00, 0x00,
            0x00, 0x00, 0x00, 0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08,
            0x09, 0x0A, 0x0B, 0xFF, 0xC4, 0x00, 0xB5, 0x10, 0x00, 0x02, 0x01, 0x03,
            0x03, 0x02, 0x04, 0x03, 0x05, 0x05, 0x04, 0x04, 0x00, 0x00, 0x01, 0x7D,
            0xFF, 0xDA, 0x00, 0x08, 0x01, 0x01, 0x00, 0x00, 0x3F, 0x00, 0xFB, 0xD3,
            0xFF, 0xD9
        ])
        
        headers = {
            'Authorization': f'Bearer {HF_TOKEN}',
            'Content-Type': 'image/jpeg',
        }
        
        print(f"🚀 Sending binary JPEG data (like curl)...")
        print(f"Binary data size: {len(test_jpeg)} bytes")
        response = requests.post(
            HF_API_URL,
            headers=headers,
            data=test_jpeg,
            timeout=30
        )
        
        print(f"📊 Response Status: {response.status_code}")
        print(f"Response: {response.text[:500]}")
        if response.status_code == 200:
            print(f"✅ Binary format works!")
            try:
                print(json.dumps(response.json(), indent=2))
            except:
                print(response.text)
        else:
            print(f"Response details: {response.headers}")
            
    except Exception as e:
        print(f"❌ Exception: {e}")
        import traceback
        traceback.print_exc()

if __name__ == "__main__":
    print("🧪 HF Crop Disease Detection API Test")
    print("=" * 50)
    print(f"API Endpoint: {HF_API_URL}")
    print(f"HF Token: {HF_TOKEN[:20]}..." if HF_TOKEN else "❌ No token")
    print("=" * 50)
    
    # Try to find a test image
    test_images = [
        "test_image.jpg",
        "assets/images/test.jpg",
        "test.jpg",
        "sample.jpg",
    ]
    
    success = False
    for img_path in test_images:
        if Path(img_path).exists():
            success = test_with_image(img_path)
            if success:
                break
    
    if not success:
        print("\n⚠️  No test image found. Trying alternative formats...")
        test_alternative_formats()
    
    print("\n" + "=" * 50)
    print("Test completed!")
