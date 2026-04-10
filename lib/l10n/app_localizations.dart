import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_mr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
    Locale('gu'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'kisan ai'**
  String get appTitle;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @market.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get market;

  /// No description provided for @detection.
  ///
  /// In en, this message translates to:
  /// **'Detection'**
  String get detection;

  /// No description provided for @weather.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get weather;

  /// No description provided for @rent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get rent;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @hindi.
  ///
  /// In en, this message translates to:
  /// **'हिंदी (Hindi)'**
  String get hindi;

  /// No description provided for @marathi.
  ///
  /// In en, this message translates to:
  /// **'मराठी (Marathi)'**
  String get marathi;

  /// No description provided for @gujarati.
  ///
  /// In en, this message translates to:
  /// **'ગુજરાતી (Gujarati)'**
  String get gujarati;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @listening.
  ///
  /// In en, this message translates to:
  /// **'Listening...'**
  String get listening;

  /// No description provided for @speaking.
  ///
  /// In en, this message translates to:
  /// **'Speaking...'**
  String get speaking;

  /// No description provided for @typeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get typeMessage;

  /// No description provided for @voiceInput.
  ///
  /// In en, this message translates to:
  /// **'Voice Input'**
  String get voiceInput;

  /// No description provided for @stopSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Stop Speaking'**
  String get stopSpeaking;

  /// No description provided for @marketPrices.
  ///
  /// In en, this message translates to:
  /// **'Market Prices'**
  String get marketPrices;

  /// No description provided for @selectedCommodities.
  ///
  /// In en, this message translates to:
  /// **'Selected Commodities'**
  String get selectedCommodities;

  /// No description provided for @noPricesAvailable.
  ///
  /// In en, this message translates to:
  /// **'No prices available'**
  String get noPricesAvailable;

  /// No description provided for @uploadImage.
  ///
  /// In en, this message translates to:
  /// **'Upload Image'**
  String get uploadImage;

  /// No description provided for @captureImage.
  ///
  /// In en, this message translates to:
  /// **'Capture Image'**
  String get captureImage;

  /// No description provided for @cropDetection.
  ///
  /// In en, this message translates to:
  /// **'Crop Disease Detection'**
  String get cropDetection;

  /// No description provided for @diseaseDetected.
  ///
  /// In en, this message translates to:
  /// **'Disease Detected'**
  String get diseaseDetected;

  /// No description provided for @confidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence'**
  String get confidence;

  /// No description provided for @noImageSelected.
  ///
  /// In en, this message translates to:
  /// **'No image selected'**
  String get noImageSelected;

  /// No description provided for @currentWeather.
  ///
  /// In en, this message translates to:
  /// **'Current Weather'**
  String get currentWeather;

  /// No description provided for @temperature.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get temperature;

  /// No description provided for @humidity.
  ///
  /// In en, this message translates to:
  /// **'Humidity'**
  String get humidity;

  /// No description provided for @windSpeed.
  ///
  /// In en, this message translates to:
  /// **'Wind Speed'**
  String get windSpeed;

  /// No description provided for @forecast.
  ///
  /// In en, this message translates to:
  /// **'3-Day Forecast'**
  String get forecast;

  /// No description provided for @equipmentRental.
  ///
  /// In en, this message translates to:
  /// **'Equipment Rental'**
  String get equipmentRental;

  /// No description provided for @appSettings.
  ///
  /// In en, this message translates to:
  /// **'App Settings'**
  String get appSettings;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @error.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get error;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @exit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exit;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to kisan ai'**
  String get welcome;

  /// No description provided for @welcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Your AI-powered agricultural assistant'**
  String get welcomeMessage;

  /// No description provided for @commodityLabel.
  ///
  /// In en, this message translates to:
  /// **'Commodity'**
  String get commodityLabel;

  /// No description provided for @priceRange.
  ///
  /// In en, this message translates to:
  /// **'Price Range'**
  String get priceRange;

  /// No description provided for @minPrice.
  ///
  /// In en, this message translates to:
  /// **'Min Price'**
  String get minPrice;

  /// No description provided for @maxPrice.
  ///
  /// In en, this message translates to:
  /// **'Max Price'**
  String get maxPrice;

  /// No description provided for @modalPrice.
  ///
  /// In en, this message translates to:
  /// **'Modal Price'**
  String get modalPrice;

  /// No description provided for @state.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get state;

  /// No description provided for @district.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get district;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noResults;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @rice.
  ///
  /// In en, this message translates to:
  /// **'Rice'**
  String get rice;

  /// No description provided for @wheat.
  ///
  /// In en, this message translates to:
  /// **'Wheat'**
  String get wheat;

  /// No description provided for @jowar.
  ///
  /// In en, this message translates to:
  /// **'Jowar'**
  String get jowar;

  /// No description provided for @maize.
  ///
  /// In en, this message translates to:
  /// **'Maize'**
  String get maize;

  /// No description provided for @onion.
  ///
  /// In en, this message translates to:
  /// **'Onion'**
  String get onion;

  /// No description provided for @voiceFeatureUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice feature not available'**
  String get voiceFeatureUnavailable;

  /// No description provided for @chatWithAI.
  ///
  /// In en, this message translates to:
  /// **'Chat with AI Assistant'**
  String get chatWithAI;

  /// No description provided for @askAnything.
  ///
  /// In en, this message translates to:
  /// **'Ask me anything about farming!'**
  String get askAnything;

  /// No description provided for @voiceEnabled.
  ///
  /// In en, this message translates to:
  /// **'Voice features enabled'**
  String get voiceEnabled;

  /// No description provided for @voiceDisabled.
  ///
  /// In en, this message translates to:
  /// **'Voice features disabled'**
  String get voiceDisabled;

  /// No description provided for @kisanAI.
  ///
  /// In en, this message translates to:
  /// **'Kisan AI'**
  String get kisanAI;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get welcomeBack;

  /// No description provided for @farmer.
  ///
  /// In en, this message translates to:
  /// **'Farmer'**
  String get farmer;

  /// No description provided for @introMessage.
  ///
  /// In en, this message translates to:
  /// **'Here are today\'s insights and tools to help you grow smarter.'**
  String get introMessage;

  /// No description provided for @quickWeather.
  ///
  /// In en, this message translates to:
  /// **'Quick weather'**
  String get quickWeather;

  /// No description provided for @weatherLoading.
  ///
  /// In en, this message translates to:
  /// **'Weather data is loading...'**
  String get weatherLoading;

  /// No description provided for @tempLabel.
  ///
  /// In en, this message translates to:
  /// **'Temp'**
  String get tempLabel;

  /// No description provided for @rainLabel.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get rainLabel;

  /// No description provided for @rainChance.
  ///
  /// In en, this message translates to:
  /// **'Rain chance'**
  String get rainChance;

  /// No description provided for @tomorrowMax.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow max'**
  String get tomorrowMax;

  /// No description provided for @trackedMandiFilters.
  ///
  /// In en, this message translates to:
  /// **'Tracked mandi filters'**
  String get trackedMandiFilters;

  /// No description provided for @fieldTools.
  ///
  /// In en, this message translates to:
  /// **'Field Tools'**
  String get fieldTools;

  /// No description provided for @quickAccess.
  ///
  /// In en, this message translates to:
  /// **'Quick access to farming tools and information.'**
  String get quickAccess;

  /// No description provided for @cropDiseaseDetection.
  ///
  /// In en, this message translates to:
  /// **'Crop Disease Detection'**
  String get cropDiseaseDetection;

  /// No description provided for @captureLeafPhoto.
  ///
  /// In en, this message translates to:
  /// **'Capture a leaf photo and get ranked predictions.'**
  String get captureLeafPhoto;

  /// No description provided for @aiAgronomyChat.
  ///
  /// In en, this message translates to:
  /// **'AI Agronomy Chat'**
  String get aiAgronomyChat;

  /// No description provided for @askForTreatment.
  ///
  /// In en, this message translates to:
  /// **'Ask for treatment steps, fertilizer plans, and alerts.'**
  String get askForTreatment;

  /// No description provided for @marketPricesLabel.
  ///
  /// In en, this message translates to:
  /// **'Market Prices'**
  String get marketPricesLabel;

  /// No description provided for @savedCommodities.
  ///
  /// In en, this message translates to:
  /// **'Saved commodities and daily mandi prices.'**
  String get savedCommodities;

  /// No description provided for @weatherRecommendation.
  ///
  /// In en, this message translates to:
  /// **'Weather Recommendation'**
  String get weatherRecommendation;

  /// No description provided for @planSpraying.
  ///
  /// In en, this message translates to:
  /// **'Plan spraying and harvest windows with confidence.'**
  String get planSpraying;

  /// No description provided for @equipmentRenting.
  ///
  /// In en, this message translates to:
  /// **'Equipment Renting'**
  String get equipmentRenting;

  /// No description provided for @browseEquipment.
  ///
  /// In en, this message translates to:
  /// **'Browse tractors, sprayers, and harvesters on demand.'**
  String get browseEquipment;

  /// No description provided for @homeTab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTab;

  /// No description provided for @detectTab.
  ///
  /// In en, this message translates to:
  /// **'Detect'**
  String get detectTab;

  /// No description provided for @chatTab.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatTab;

  /// No description provided for @marketTab.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get marketTab;

  /// No description provided for @weatherTab.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get weatherTab;

  /// No description provided for @rentTab.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get rentTab;

  /// No description provided for @imageInput.
  ///
  /// In en, this message translates to:
  /// **'Image Input'**
  String get imageInput;

  /// No description provided for @selectedImage.
  ///
  /// In en, this message translates to:
  /// **'Selected Image'**
  String get selectedImage;

  /// No description provided for @topPredictions.
  ///
  /// In en, this message translates to:
  /// **'Top Predictions'**
  String get topPredictions;

  /// No description provided for @treatmentGuidance.
  ///
  /// In en, this message translates to:
  /// **'Treatment Guidance'**
  String get treatmentGuidance;

  /// No description provided for @stateLabel.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get stateLabel;

  /// No description provided for @districtLabel.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get districtLabel;

  /// No description provided for @watchlistPrices.
  ///
  /// In en, this message translates to:
  /// **'Watchlist Prices'**
  String get watchlistPrices;

  /// No description provided for @fetchedResults.
  ///
  /// In en, this message translates to:
  /// **'Fetched Results'**
  String get fetchedResults;

  /// No description provided for @fetchPrices.
  ///
  /// In en, this message translates to:
  /// **'Fetch prices'**
  String get fetchPrices;

  /// No description provided for @regularCommodityWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Regular commodity watchlist'**
  String get regularCommodityWatchlist;

  /// No description provided for @customizingCommodities.
  ///
  /// In en, this message translates to:
  /// **'You are customizing commodities.'**
  String get customizingCommodities;

  /// No description provided for @usingDefaultCommodities.
  ///
  /// In en, this message translates to:
  /// **'Using default top 3 commodities. Tap \"Customize\" to select different ones.'**
  String get usingDefaultCommodities;

  /// No description provided for @customizeCommodities.
  ///
  /// In en, this message translates to:
  /// **'Customize commodities'**
  String get customizeCommodities;

  /// No description provided for @editSelection.
  ///
  /// In en, this message translates to:
  /// **'Edit selection'**
  String get editSelection;

  /// No description provided for @resetToDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset to default'**
  String get resetToDefault;

  /// No description provided for @commodityListLoadsOnFetch.
  ///
  /// In en, this message translates to:
  /// **'The commodity list loads only when you tap the fetch button.'**
  String get commodityListLoadsOnFetch;

  /// No description provided for @commoditiesLoaded.
  ///
  /// In en, this message translates to:
  /// **'{count} commodities loaded.'**
  String commoditiesLoaded(Object count);

  /// No description provided for @noPricesFetchedYet.
  ///
  /// In en, this message translates to:
  /// **'No prices fetched yet. Choose your filters and tap Fetch prices.'**
  String get noPricesFetchedYet;

  /// No description provided for @noWatchlistRecords.
  ///
  /// In en, this message translates to:
  /// **'No watchlist price records found for the selected date.'**
  String get noWatchlistRecords;

  /// No description provided for @allMarketRowsReturned.
  ///
  /// In en, this message translates to:
  /// **'All market rows returned for the selected state, district, and date.'**
  String get allMarketRowsReturned;

  /// No description provided for @fetchedMandiRows.
  ///
  /// In en, this message translates to:
  /// **'Fetched mandi rows will appear here after you tap Fetch prices.'**
  String get fetchedMandiRows;

  /// No description provided for @noMarketDataAvailable.
  ///
  /// In en, this message translates to:
  /// **'No market data available.'**
  String get noMarketDataAvailable;

  /// No description provided for @searchMandiPrices.
  ///
  /// In en, this message translates to:
  /// **'Search mandi prices'**
  String get searchMandiPrices;

  /// No description provided for @onlyStatesAndDistricts.
  ///
  /// In en, this message translates to:
  /// **'Only states and districts returned by the mandi API are listed here. Your last valid choice is saved.'**
  String get onlyStatesAndDistricts;

  /// No description provided for @selectStateAndDistrict.
  ///
  /// In en, this message translates to:
  /// **'Select a state and district, then tap Fetch prices.'**
  String get selectStateAndDistrict;

  /// No description provided for @chooseCommodities.
  ///
  /// In en, this message translates to:
  /// **'Choose commodities'**
  String get chooseCommodities;

  /// No description provided for @searchCommodity.
  ///
  /// In en, this message translates to:
  /// **'Search commodity'**
  String get searchCommodity;

  /// No description provided for @noCommoditiesFound.
  ///
  /// In en, this message translates to:
  /// **'No commodities found.'**
  String get noCommoditiesFound;

  /// No description provided for @resetDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset Default'**
  String get resetDefault;

  /// No description provided for @weatherSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Location lookup, recent history, forecast charts, and crop guidance.'**
  String get weatherSubtitle;

  /// No description provided for @findAPlace.
  ///
  /// In en, this message translates to:
  /// **'Find a place'**
  String get findAPlace;

  /// No description provided for @searchCityOrDistrict.
  ///
  /// In en, this message translates to:
  /// **'Search city or district'**
  String get searchCityOrDistrict;

  /// No description provided for @refreshWeather.
  ///
  /// In en, this message translates to:
  /// **'Refresh weather'**
  String get refreshWeather;

  /// No description provided for @recentTemperature.
  ///
  /// In en, this message translates to:
  /// **'Recent temperature'**
  String get recentTemperature;

  /// No description provided for @last7DaysAvgTemp.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days average temperature'**
  String get last7DaysAvgTemp;

  /// No description provided for @upcomingTemperature.
  ///
  /// In en, this message translates to:
  /// **'Upcoming temperature'**
  String get upcomingTemperature;

  /// No description provided for @next7DaysAvgTemp.
  ///
  /// In en, this message translates to:
  /// **'Next 7 days average temperature'**
  String get next7DaysAvgTemp;

  /// No description provided for @windTrend.
  ///
  /// In en, this message translates to:
  /// **'Wind trend'**
  String get windTrend;

  /// No description provided for @next7DaysWindOutlook.
  ///
  /// In en, this message translates to:
  /// **'Next 7 days wind speed outlook'**
  String get next7DaysWindOutlook;

  /// No description provided for @recentFieldHistory.
  ///
  /// In en, this message translates to:
  /// **'Recent field history'**
  String get recentFieldHistory;

  /// No description provided for @last7DaysOpenMeteo.
  ///
  /// In en, this message translates to:
  /// **'The last 7 days from Open-Meteo'**
  String get last7DaysOpenMeteo;

  /// No description provided for @upcomingForecast.
  ///
  /// In en, this message translates to:
  /// **'Upcoming forecast'**
  String get upcomingForecast;

  /// No description provided for @next7DaysOpenMeteo.
  ///
  /// In en, this message translates to:
  /// **'Next 7 days from Open-Meteo'**
  String get next7DaysOpenMeteo;

  /// No description provided for @temperatureLabel.
  ///
  /// In en, this message translates to:
  /// **'Temperature'**
  String get temperatureLabel;

  /// No description provided for @feelsLike.
  ///
  /// In en, this message translates to:
  /// **'Feels like'**
  String get feelsLike;

  /// No description provided for @humidityLabel.
  ///
  /// In en, this message translates to:
  /// **'Humidity'**
  String get humidityLabel;

  /// No description provided for @windLabel.
  ///
  /// In en, this message translates to:
  /// **'Wind'**
  String get windLabel;

  /// No description provided for @rainNow.
  ///
  /// In en, this message translates to:
  /// **'Rain now'**
  String get rainNow;

  /// No description provided for @code.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get code;

  /// No description provided for @historyAvgTemp.
  ///
  /// In en, this message translates to:
  /// **'History avg temp'**
  String get historyAvgTemp;

  /// No description provided for @historyRain.
  ///
  /// In en, this message translates to:
  /// **'History rain'**
  String get historyRain;

  /// No description provided for @forecastAvgTemp.
  ///
  /// In en, this message translates to:
  /// **'Forecast avg temp'**
  String get forecastAvgTemp;

  /// No description provided for @forecastRain.
  ///
  /// In en, this message translates to:
  /// **'Forecast rain'**
  String get forecastRain;

  /// No description provided for @cropSuitability.
  ///
  /// In en, this message translates to:
  /// **'Crop suitability'**
  String get cropSuitability;

  /// No description provided for @noAdvisoryAvailable.
  ///
  /// In en, this message translates to:
  /// **'No advisory available yet.'**
  String get noAdvisoryAvailable;

  /// No description provided for @selectState.
  ///
  /// In en, this message translates to:
  /// **'Select a state'**
  String get selectState;

  /// No description provided for @selectDistrict.
  ///
  /// In en, this message translates to:
  /// **'Select a district'**
  String get selectDistrict;

  /// No description provided for @uploadLeafPhoto.
  ///
  /// In en, this message translates to:
  /// **'Upload a leaf photo to see probabilities.'**
  String get uploadLeafPhoto;

  /// No description provided for @healthyResult.
  ///
  /// In en, this message translates to:
  /// **'Healthy result'**
  String get healthyResult;

  /// No description provided for @healthyClassMessage.
  ///
  /// In en, this message translates to:
  /// **'The top result is a healthy class, so disease chemicals are not suggested for this image.'**
  String get healthyClassMessage;

  /// No description provided for @treatmentAdviceNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Treatment advice is not available yet.'**
  String get treatmentAdviceNotAvailable;

  /// No description provided for @diseaseDetectedWith.
  ///
  /// In en, this message translates to:
  /// **'Disease detected: {label}'**
  String diseaseDetectedWith(Object label);

  /// No description provided for @topResultConfidence.
  ///
  /// In en, this message translates to:
  /// **'The top result is a disease class with {confidence}% confidence. Review the ranked predictions and treatment guidance below.'**
  String topResultConfidence(Object confidence);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'gu', 'hi', 'mr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
    case 'mr':
      return AppLocalizationsMr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
