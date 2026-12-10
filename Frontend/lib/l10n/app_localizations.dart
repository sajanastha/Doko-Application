import 'package:flutter/material.dart';

/// Runtime localization for Doko (English + Nepali).
///
/// The app's text lives in the two maps below. Look strings up with
/// `context.l10n.t('someKey')`. Keeping everything in one place means the
/// whole UI can switch language at runtime without restarting.
class AppLocalizations {
  final Locale locale;

  const AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    final loc = Localizations.of<AppLocalizations>(context, AppLocalizations);
    assert(loc != null, 'AppLocalizations not found in the widget tree.');
    return loc ?? const AppLocalizations(Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [Locale('en'), Locale('ne')];

  bool get isNepali => locale.languageCode == 'ne';

  String t(String key) {
    final map = isNepali ? _ne : _en;
    return map[key] ?? _en[key] ?? key;
  }

  String errorMessage(String? message) {
    final value = message?.trim() ?? '';
    if (value.isEmpty) return t('somethingWentWrong');
    if (isNepali && RegExp(r'[\u0900-\u097F]').hasMatch(value)) return value;

    switch (value) {
      case 'Please fill in all required fields.':
        return t('fillAllRequiredFields');
      case 'Please enter a valid email address':
      case 'Please enter a valid email address.':
        return t('invalidEmail');
      case 'Please enter a valid phone number':
      case 'Please enter a valid phone number.':
        return t('invalidPhoneNumber');
      case 'Incorrect email/username or password.':
        return t('invalidCredentials');
      case 'Your session has expired. Please log in again.':
        return t('sessionExpired');
      case 'Too many attempts. Please wait a little and try again.':
        return t('tooManyAttempts');
      case 'The server ran into a problem. Please try again.':
        return t('serverError');
      case 'The server took too long to respond. Please try again.':
        return t('serverTimeout');
      case 'Passwords do not match':
        return t('passwordsDoNotMatch');
      case 'Could not open the chat connection.':
        return t('chatConnectionUnavailable');
      case 'Chat connection failed. Retrying...':
        return t('chatConnectionRetrying');
      case 'Chat connection lost. Reconnecting...':
        return t('chatConnectionLost');
      case 'Could not open the notification connection.':
        return t('notificationConnectionUnavailable');
      case 'Notification connection failed. Retrying...':
        return t('notificationConnectionRetrying');
      case 'You cannot receive notifications for this account.':
        return t('notificationsUnavailable');
      case 'Message could not be sent. Please try again.':
        return t('messageSendFailed');
      case 'Could not update this listing.':
        return t('listingUpdateFailed');
      case 'Could not load produce.':
        return t('couldNotLoadProduce');
      case 'Could not load your produce.':
        return t('couldNotLoadYourProduce');
      case 'Could not load your orders.':
        return t('couldNotLoadYourOrders');
      case 'Could not load incoming orders.':
        return t('couldNotLoadIncomingOrders');
      case 'Could not load your notifications.':
        return t('couldNotLoadNotifications');
      case 'Could not update the notification.':
        return t('couldNotUpdateNotification');
      case 'Could not mark notifications as read.':
        return t('couldNotMarkNotificationsRead');
      case 'Could not load this conversation.':
        return t('couldNotLoadConversation');
      case 'Could not load your profile.':
        return t('couldNotLoadProfile');
      case 'Could not load this order.':
        return t('couldNotLoadOrder');
      case 'Could not update this image.':
        return t('couldNotUpdateImage');
      case 'Could not load your messages.':
        return t('couldNotLoadMessages');
      case 'Could not start the conversation.':
        return t('couldNotStartConversation');
      case 'Something went wrong. Please try again.':
        return t('somethingWentWrong');
    }

    if (value.startsWith("Can't reach the server at ")) {
      return t('serverUnreachable');
    }
    final normalized = value.toLowerCase();
    if (normalized.contains('email') && normalized.contains('valid')) {
      return t('invalidEmail');
    }
    if (normalized.contains('phone') && normalized.contains('valid')) {
      return t('invalidPhoneNumber');
    }
    if (normalized.contains('password') && normalized.contains('short')) {
      return t('passwordTooShort');
    }
    if (normalized.contains('required')) return t('fieldRequired');
    if (normalized.contains('already exists') ||
        normalized.contains('already registered')) {
      return t('accountAlreadyExists');
    }
    if (normalized.contains('no active account') ||
        normalized.contains('invalid credentials')) {
      return t('invalidCredentials');
    }
    return isNepali ? t('somethingWentWrong') : value;
  }

  String businessTypeLabel(String value) {
    switch (value) {
      case 'Shop':
        return t('businessTypeShop');
      case 'Restaurant':
        return t('businessTypeRestaurant');
      case 'Wholesale':
        return t('businessTypeWholesale');
      case 'Retail':
        return t('businessTypeRetail');
      default:
        return t('other');
    }
  }

  // ---- Parameterised strings -------------------------------------------

  String countListingsAvailable(int n) => isNepali
      ? (n == 1 ? 'आज १ उत्पादन उपलब्ध' : 'आज $n उत्पादन उपलब्ध')
      : (n == 1 ? '1 listing available today' : '$n listings available today');

  String countOrdersWaiting(int n) => isNepali
      ? (n == 1 ? '१ अर्डर पर्खाइमा' : '$n अर्डर पर्खाइमा')
      : (n == 1 ? '1 order waiting' : '$n orders waiting');

  String countNeedingAttention(int n) => isNepali
      ? (n == 1 ? '१ चर्चा आवश्यक' : '$n चर्चा आवश्यक')
      : (n == 1 ? '1 needs attention' : '$n need attention');

  String deleteProduceTitle(String name) =>
      isNepali ? '$name मेटाउने हो?' : 'Delete "$name"?';

  String get deleteProduceBody => isNepali
      ? 'यसले यो उत्पादन सूची स्थायी रूपमा मेटाउनेछ।'
      : 'This will permanently remove this produce listing.';

  String confirmDeclineTitle(String name) =>
      isNepali ? 'अर्डर अस्वीकार गर्ने हो?' : 'Decline order?';

  String get confirmDeclineBody => isNepali
      ? 'ग्राहकलाई यो अर्डर अस्वीकार भएको जानकारी दिइनेछ।'
      : 'The buyer will be notified that this order was declined.';

  String confirmDeleteAccount() =>
      isNepali ? 'खाता मेटाउने हो?' : 'Delete account?';

  String ordersWaitingReply(int n) => isNepali
      ? (n == 1
            ? '१ अर्डरले तपाईंको जवाफ पर्खिरहेको छ'
            : '$n अर्डरले तपाईंको जवाफ पर्खिरहेका छन्')
      : (n == 1
            ? '1 order waiting for your reply'
            : '$n orders waiting for your reply');

  String produceDeleted(String name) =>
      isNepali ? '$name मेटाइयो' : '$name deleted';

  String fromFarms(int n) => isNepali
      ? (n == 1 ? '१ खेतबाट' : '$n खेतबाट')
      : (n == 1 ? 'From 1 farm' : 'From $n farms');

  String orderNumber(String id) => isNepali ? 'अर्डर #$id' : 'Order #$id';

  String deleteListingBody(String name) => isNepali
      ? '$name बजारबाट हटाइनेछ। यो पूर्ववत गर्न सकिँदैन।'
      : '$name will be removed from the marketplace. '
            'This cannot be undone.';

  String pricePerUnit(String unit) =>
      isNepali ? 'प्रति $unit मूल्य (रु)' : 'Price per $unit (Rs)';

  String ongoingCount(int n) => isNepali ? '$n चालु' : '$n ongoing';

  String upToAvailable(String qty) =>
      isNepali ? 'बढीमा $qty उपलब्ध' : 'Up to $qty available';

  String statusLabel(String status) {
    switch (status) {
      case 'pending':
        return t('statusPending');
      case 'accepted':
        return t('statusConfirmed');
      case 'packed':
        return t('statusPacked');
      case 'in_transit':
      case 'in-transit':
        return t('statusInTransit');
      case 'delivered':
        return t('statusDelivered');
      case 'rejected':
      case 'declined':
        return t('statusDeclined');
      case 'cancelled':
        return t('statusCancelled');
      case 'completed':
        return t('statusCompleted');
      default:
        return t('statusUnknown');
    }
  }

  /// Localized headline for a notification's `type`.
  String notificationTitle(String type) {
    switch (type) {
      case 'chat_message':
        return isNepali ? 'नयाँ सन्देश' : 'New message';
      case 'order_received':
        return isNepali ? 'नयाँ अर्डर प्राप्त भयो' : 'New order received';
      case 'order_accepted':
        return isNepali ? 'अर्डर स्वीकृत भयो' : 'Order accepted';
      case 'order_rejected':
        return isNepali ? 'अर्डर अस्वीकृत भयो' : 'Order rejected';
      case 'order_completed':
        return isNepali ? 'अर्डर सम्पन्न भयो' : 'Order completed';
      case 'order_cancelled':
        return isNepali ? 'अर्डर रद्द गरियो' : 'Order cancelled';
      case 'order_status':
        return isNepali ? 'अर्डर अपडेट भयो' : 'Order updated';
      default:
        return t('notifications');
    }
  }

  String timeAgo(DateTime? created) {
    if (created == null) return '';
    final diff = DateTime.now().difference(created);
    if (diff.inMinutes < 1) return t('justNow');
    if (diff.inMinutes < 60) {
      return isNepali
          ? '${diff.inMinutes} मिनेट अघि'
          : '${diff.inMinutes} min ago';
    }
    if (diff.inHours < 24) {
      return isNepali ? '${diff.inHours} घण्टा अघि' : '${diff.inHours} h ago';
    }
    if (diff.inDays < 7) {
      return isNepali ? '${diff.inDays} दिन अघि' : '${diff.inDays} d ago';
    }
    return '${created.day}/${created.month}/${created.year}';
  }

  String clockTime(DateTime? value) {
    if (value == null) return '';
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    if (!isNepali) return '$hour:$minute ${value.hour < 12 ? 'AM' : 'PM'}';
    final period = value.hour < 12
        ? 'बिहान'
        : value.hour < 17
        ? 'दिउँसो'
        : 'बेलुका';
    return '$hour:$minute $period';
  }

  String money(double v) => isNepali ? 'रु ${_trim(v)}' : 'Rs ${_trim(v)}';

  String moneyPerUnit(double v, String unit) =>
      isNepali ? 'रु ${_trim(v)}/$unit' : 'Rs ${_trim(v)}/$unit';

  String quantity(double q, String unit) => '${_trim(q)} $unit';

  String stock(double q, String unit) =>
      isNepali ? '${_trim(q)} $unit बाँकी' : '${_trim(q)} $unit left';

  String listingsCount(int n) => isNepali
      ? (n == 1 ? '१ सूची' : '$n सूची')
      : (n == 1 ? '1 listing' : '$n listings');

  String buyerWithType(String type) => '${t('businessBuyer')} · $type';

  String conversationContext(String productName, String? orderId) {
    if (productName.trim().isNotEmpty) return productName;
    if (orderId != null && orderId.isNotEmpty) return orderNumber(orderId);
    return t('generalChat');
  }

  String lastMessagePreview(String content, bool isMine) {
    if (content.trim().isEmpty) return t('noMessagesYet');
    return isMine ? '${t('you')}: $content' : content;
  }

  String? notificationBody(String type, {String? actorName}) {
    final name = actorName?.trim();
    final localizedName = name == null || name.isEmpty ? t('someone') : name;
    switch (type) {
      case 'order_received':
        return t('notificationOrderReceivedBody');
      case 'order_accepted':
        return t('notificationOrderAcceptedBody')
            .replaceAll('{name}', localizedName);
      case 'order_rejected':
        return t('notificationOrderRejectedBody')
            .replaceAll('{name}', localizedName);
      case 'order_completed':
        return t('notificationOrderCompletedBody')
            .replaceAll('{name}', localizedName);
      case 'order_cancelled':
        return t('notificationOrderCancelledBody')
            .replaceAll('{name}', localizedName);
      case 'order_status':
        return t('notificationOrderStatusBody');
      default:
        return null;
    }
  }

  String produceCategory(String category, String otherCategory) {
    if (category == 'other' && otherCategory.trim().isNotEmpty) {
      return otherCategory;
    }
    final key = 'cat_$category';
    return _en.containsKey(key) ? t(key) : category;
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales
      .map((l) => l.languageCode)
      .contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

// ---------------------------------------------------------------------------
// English
// ---------------------------------------------------------------------------
const Map<String, String> _en = {
  // App-wide
  'appName': 'Doko',
  'appTagline': 'Fresh from farm to your shelf, every morning',
  'languageEnglish': 'English',
  'languageNepali': 'नेपाली',

  // Common / shared
  'save': 'Save',
  'cancel': 'Cancel',
  'back': 'Back',
  'viewAll': 'View all',
  'viewOrder': 'View order',
  'manage': 'Manage',
  'seeAll': 'See all',
  'loading': 'Loading...',
  'tryAgain': 'Try again',
  'somethingWentWrong': 'Something went wrong. Please try again.',
  'noInternetConnection': 'No internet connection',
  'continueLabel': 'Continue',
  'delete': 'Delete',
  'edit': 'Edit',
  'close': 'Close',
  'retry': 'Retry',
  'or': 'OR',
  'optional': 'optional',
  'required': 'Required',
  'none': 'None',
  'yes': 'Yes',
  'no': 'No',

  // Auth: welcome
  'login': 'Log in',
  'register': 'Register',

  // Auth: role selection
  'chooseRole': 'How will you use Doko?',
  'roleShopOwner': 'I own a shop',
  'roleShopOwnerSubtitle': 'Buy fresh, directly from local farms',
  'roleFarmer': "I'm a farmer",
  'roleFarmerSubtitle': 'Sell your harvest to nearby shops',
  'continueAsShopOwner': 'Continue as shop owner',
  'continueAsFarmer': 'Continue as farmer',
  'roleHeadline': 'Good farm.\nCloser than you think.',
  'roleSubtitle': 'Local farmers. Local shops. Fair prices. Fresh produce.',
  'grownNearSharedFair': 'GROWN NEAR. SHARED FAIR.',
  'fromFarmsAroundYou': 'From farms around you',
  'alreadyPartOfDoko': 'Already part of doko? ',
  'signIn': 'Sign in',

  // Auth: login
  'welcomeBack': 'Welcome back.',
  'welcomeBackSubtitle': 'Your next fresh connection is right here.',
  'usernameOrEmail': 'Username/Email',
  'password': 'Password',
  'rememberMe': 'Remember Me',
  'forgotPassword': 'Forgot password?',
  'newToDoko': 'New to Doko?',
  'createAccount': 'Create an account',
  'alreadyHaveAccount': 'Already have an account?',
  'loginEmailHint': 'The email you registered with',
  'signInWithGoogle': 'Sign in with Google',
  'signInWithApple': 'Sign in with Apple',
  'dontHaveAccount': "Don't have an account? ",

  // Auth: registration
  'help': 'Help',
  'joinCommunityLabel': 'Join your local food community',
  'grownLocallyLabel': 'Grown by you. Shared locally.',
  'shopOwnerRegisterTitle': 'Fresh starts for your shop.',
  'shopOwnerRegisterSubtitle':
      'Buy fresh, buy local. Connect directly with farmers near you.',
  'farmerRegisterTitle': 'Let your farm grow further.',
  'farmerRegisterSubtitle':
      'Sell straight to local shops. Fewer middlemen, better returns.',
  'fullName': 'Full name',
  'shopName': 'Shop name',
  'farmName': 'Farm name',
  'mobileNumber': 'Mobile number',
  'shopAddress': 'Shop address',
  'farmLocation': 'Farm location',
  'whatDoYouGrow': 'What do you grow?',
  'createPassword': 'Create a password',
  'confirmPassword': 'Confirm password',
  'passwordHint': 'Use at least 8 characters, including a number',
  'agreeToTerms': "I agree to Doko's Terms of service and Privacy policy",
  'createShopAccount': 'Create shop account',
  'createFarmAccount': 'Create farm account',

  // Marketplace (shop owner)
  'goodMorning': 'Good morning',
  'searchProduceOrFarmers': 'Search produce or farmers',
  'allProduce': 'All produce',
  'vegetables': 'Vegetables',
  'fruits': 'Fruits',
  'freshFromNearbyFarms': 'Fresh from nearby farms',
  'comparePrices': 'Compare local farmers',
  'yourQuantity': 'Your quantity',
  'addToCart': 'Add to cart',
  'minimumOrder': 'Min order',

  // Orders
  'orderConfirmed': 'Order confirmed',
  'freshnessOnItsWay': 'Freshness is on its way.',
  'yourOrder': 'Your order',
  'produceSubtotal': 'Produce subtotal',
  'farmDelivery': 'Farm delivery',
  'payOnDelivery': 'Pay on delivery',
  'paymentArrangement': 'Payment arrangement',
  'cashAfterDelivery': 'Cash after delivery.',
  'onlinePaymentThroughChat': 'Arrange online payment through Doko chat only. Doko does not process payments.',
  'arrangeOnlinePayment': 'Arrange online payment in chat',
  'repeatThisOrder': 'Repeat this order',
  'viewMyOrders': 'View my orders',
  'myOrders': 'My orders',
  'arrivingTomorrow': 'Arriving tomorrow',
  'yourWeeklyEssentials': 'Your weekly essentials',
  'recentlyDelivered': 'Recently delivered',
  'reorder': 'Reorder',
  'skipNext': 'Skip next',
  'pauseOrder': 'Pause order',

  // Order status labels
  'statusPending': 'Pending',
  'statusConfirmed': 'Confirmed',
  'statusPacked': 'Packed',
  'statusInTransit': 'In transit',
  'statusDelivered': 'Delivered',
  'statusDeclined': 'Declined',
  'statusUnknown': 'Unknown',

  // Farmer: profile & dashboard
  'meetYourFarmer': 'Meet your farmer',
  'followFarm': 'Follow farm',
  'following': 'Following',
  'message': 'Message',
  'fromTheFarm': 'From the farm',
  'allUpdates': 'All updates',
  'seasonalListings': 'seasonal listings',
  'hello': 'Hello',
  'confirmedSalesThisWeek': 'Confirmed sales this week',
  'readyForTomorrow': 'Ready for tomorrow',
  'startPacking': 'Start packing',
  'addProduceListing': 'Add produce listing',

  // Farmer: produce inventory & listing form
  'myProduce': 'My produce',
  'editProduce': 'Edit produce',
  'produceName': 'Produce name',
  'priceRs': 'Price (Rs)',
  'unit': 'Unit',
  'expectedStockKg': 'Expected stock (kg)',
  'minimumOrderKg': 'Minimum order (kg)',
  'availability': 'Availability',
  'availableNow': 'Available now',
  'preOrder': 'Pre-order',
  'unavailable': 'Unavailable',
  'markAsSurplus': 'Mark as surplus',
  'notesForShopOwners': 'Notes for shop owners',
  'saveChanges': 'Save changes',
  'addProduce': 'Add produce',

  // Farmer: incoming orders
  'incomingOrders': 'Incoming orders',
  'accept': 'Accept',
  'acceptOrder': 'Accept order',
  'acceptPreOrder': 'Accept pre-order',
  'decline': 'Decline',
  'markAsPacked': 'Mark as packed',

  // Account (shared + role-specific)
  'myAccount': 'My account',
  'myFarm': 'My farm',
  'editProfile': 'Edit profile',
  'ordersPlaced': 'Orders placed',
  'farmsFollowed': 'Farms followed',
  'repeatOrders': 'Repeat orders',
  'followedFarms': 'Followed farms',
  'deliveryAddresses': 'Delivery addresses',
  'notificationsAndPreferences': 'Notifications & preferences',
  'helpAndSupport': 'Help & support',
  'logOut': 'Log out',
  'paymentsAndEarnings': 'Payments & earnings',

  // Validation
  'fieldRequired': 'This field is required',
  'fillAllRequiredFields': 'Please fill in all required fields',
  'invalidPhoneNumber': 'Please enter a valid phone number',
  'passwordTooShort': 'Password must be at least 8 characters',
  'passwordsDoNotMatch': 'Passwords do not match',
  'enterValidQuantity': 'Please enter a valid quantity',
  'priceCannotBeNegative': 'Price cannot be negative',
  'mustAgreeToTerms': 'You must agree to the Terms of Service to continue',

  // Registration extras
  'email': 'Email',
  'fullNameHint': 'Your full name',
  'businessType': 'Business type',
  'shopNameHint': 'e.g. Maya Fresh Store',
  'businessTypeHint': 'e.g. Grocery, Restaurant, Hotel',
  'shopAddressHint': 'Area, municipality or city',
  'farmLocationHint': 'Village or municipality',
  'district': 'District',
  'districtHint': 'e.g. Lalitpur',
  'reenterPassword': 'Re-enter your password',
  'shopOwner': 'Shop owner',
  'farmer': 'Farmer',
  'business': 'Business',
  'farmerProfile': 'Farmer profile',
  'shopProfile': 'Shop profile',
  'noDetailsAvailable': 'No public details available.',
  'invalidEmail': 'Please enter a valid email address',
  'registerBusinessSuccess':
      'Successfully registered as a Business! Please log in.',
  'registerFarmerSuccess':
      'Successfully registered as a Farmer! Please log in.',
  'iAgreeToDoko': "I agree to Doko's ",
  'termsOfService': 'Terms of service',
  'andConnector': ' and ',
  'privacyPolicy': 'Privacy policy',

  // Navigation & shared screen labels
  'home': 'Home',
  'products': 'Products',
  'orders': 'Orders',
  'messages': 'Messages',
  'notifications': 'Notifications',
  'markAllRead': 'Mark all read',
  'notificationsEmptyTitle': 'No notifications yet',
  'notificationsEmptySubtitle': 'Order and message updates will appear here.',
  'notificationsAllRead': 'All notifications marked as read',
  'profile': 'Profile',
  'overview': 'Overview',
  'readyForDelivery': 'Ready for delivery',
  'viewOrders': 'View orders',
  'yourProduce': 'Your produce',
  'noProduceListed': 'You have not listed any produce yet.',
  'confirmedSales': 'Confirmed sales',
  'activeOrders': 'Active orders',
  'liveListings': 'Live listings',
  'completedOrders': 'Completed orders',
  'accepted': 'Accepted',
  'noAcceptedOrders': 'No accepted orders to deliver right now.',
  'noOrdersWaiting': 'No orders waiting',
  'tapToReview': 'Tap to review and accept',
  'allCaughtUp': "You're all caught up",
  'there': 'there',
  'deleteProductTitle': 'Delete product?',
  'productActions': 'Product actions',
  'editProduct': 'Edit Product',
  'deleteProduct': 'Delete Product',
  'active': 'Active',
  'inactive': 'Inactive',

  // Marketplace & business orders
  'browse': 'Browse',
  'farmers': 'Farmers',
  'account': 'Account',
  'freshProduceForYou': 'Fresh produce for you',
  'farmsNearYou': 'Farms near you',
  'loadingProduce': 'Loading produce...',
  'noProduceListedYet': 'No produce listed yet',
  'noFarmsYet': 'No farms yet',
  'refresh': 'Refresh',
  'all': 'All',
  'pending': 'Pending',
  'confirmed': 'Confirmed',
  'history': 'History',
  'noOrdersHere': 'No orders here',
  'ordersAppearHere': 'Orders you place will appear here.',
  'confirmedByFarmer': 'Confirmed by the farmer',
  'received': 'Received',
  'declinedByFarmer': 'Declined by the farmer',
  'cancelledInfo': 'Cancelled',
  'awaitingConfirmation': 'Awaiting confirmation',
  'cancelThisOrder': 'Cancel this order?',
  'keepIt': 'Keep it',
  'cancelOrder': 'Cancel order',
  'orderCancelled': 'Order cancelled',
  'produce': 'Produce',
  'quantity': 'Quantity',
  'price': 'Price',
  'total': 'Total',
  'status': 'Status',
  'placed': 'Placed',
  'note': 'Note',
  'viewDetails': 'View Details',
  'markedAsReceived': 'Marked as received',
  'statusCancelled': 'Cancelled',
  'statusCompleted': 'Completed',
  'justNow': 'Just now',

  // Produce inventory
  'visible': 'Visible',
  'hidden': 'Hidden',
  'noListingsHere': 'No listings here yet',
  'tapAddListingToSell': 'Tap "Add produce listing" to sell your harvest.',
  'listingHidden': 'Listing hidden from shops',
  'listingVisible': 'Listing is now visible',
  'deleteListingTitle': 'Delete listing?',
  'listingDeleted': 'Listing deleted',
  'listingActions': 'Listing actions',
  'editListing': 'Edit listing',
  'hideFromShops': 'Hide from shops',
  'showToShops': 'Show to shops',

  // Add / edit produce
  'cat_wheat': 'Wheat',
  'cat_rice': 'Rice',
  'cat_maize': 'Maize',
  'cat_soybean': 'Soybean',
  'cat_other': 'Other (vegetables, fruit...)',
  'enterQuantityAndUnit': 'Enter quantity and unit',
  'imageInvalidFormat': 'Please choose a JPG, JPEG, or PNG image.',
  'imageTooLarge': 'Image is too large. Please choose one under 5 MB.',
  'cameraPermissionError':
      'Could not open the camera. Please allow camera access and try again.',
  'galleryPermissionError':
      'Could not open the gallery. Please allow photo access and try again.',
  'cameraError': 'Could not take a photo. Please try again.',
  'galleryError': 'Could not choose a photo. Please try again.',
  'changeProfilePicture': 'Change profile picture',
  'changeCoverImage': 'Change cover image',
  'profilePictureUpdated': 'Profile picture updated',
  'coverImageUpdated': 'Cover image updated',
  'profilePictureRemoved': 'Profile picture removed',
  'coverImageRemoved': 'Cover image removed',
  'couldNotUpdateImage': 'Could not update the image. Please try again.',
  'removeProfilePictureTitle': 'Remove profile picture?',
  'removeCoverImageTitle': 'Remove cover image?',
  'removeImageBody': 'You can add a new one at any time.',
  'priceGreaterThanZero': 'Please enter a price greater than zero',
  'listingUpdated': 'Listing updated',
  'listingAdded': 'Listing added',
  'deleteThisListingTitle': 'Delete this listing?',
  'deleteListingHint': 'If it already has orders, hide it instead.',
  'productPhoto': 'Product photo',
  'photoHint': 'Add a clear photo so shops know what you are selling.',
  'chooseFromGallery': 'Choose from Gallery',
  'takePhoto': 'Take Photo',
  'removePhoto': 'Remove photo',
  'photoFormatNote': 'JPG, JPEG or PNG. Maximum 5 MB.',
  'noPhotoSelected': 'No product photo selected',
  'category': 'Category',
  'whatIsIt': 'What is it?',
  'whatIsItHint': 'e.g. Tomatoes',
  'quantityAvailable': 'Quantity available',
  'unitHint': 'e.g. crates',
  'pricePerUnitRs': 'Price per unit (Rs)',
  'location': 'Location',
  'locationHint': 'Village, municipality or district',
  'notesHint': 'Optional: how it was grown, when it was picked...',
  'visibleToShops': 'Visible to shops',
  'visibleToShopsHint': 'Turn off to hide this listing without deleting it.',
  'produceNameHint': 'e.g. Fresh tomatoes',

  // Incoming orders (farmer)
  'closed': 'Closed',
  'newOrdersFromShops': 'New orders from shops will show up here.',
  'orderAccepted': 'Order accepted',
  'orderDeclined': 'Order declined',
  'shopDetailsUnavailable': 'Shop details are not available yet.',
  'couldNotStartConversation': 'Could not start the conversation.',
  'newOrder': 'New order',
  'waitingForShopConfirm':
      'Waiting for the shop to confirm it received the produce.',
  'messageShop': 'Message shop',

  // Farm profile
  'acres': 'acres',
  'addYourName': 'Add your name',
  'addFarmLocation': 'Add your farm location',
  'editName': 'Edit name',
  'land': 'Land',
  'farmStock': 'Farm stock',
  'manageYourFarm': 'Manage your farm',
  'editDetailsLocation': 'Edit details & location',
  'ongoingOrders': 'Ongoing orders',
  'farmDetails': 'Farm details',
  'farmDetailsSubtitle': 'This is how businesses see your farm.',
  'phone': 'Phone',
  'enterYourName': 'Please enter your name.',
  'nameUpdated': 'Name updated',
  'couldNotSaveName': 'Could not save your name.',
  'editYourName': 'Edit your name',
  'saveName': 'Save name',
  'landMustBeNumber': 'Land must be a number, for example 110 or 2.5.',
  'stockMustBeWhole': 'Farm stock must be a whole number, for example 4.',
  'stock': 'Stock',
  'couldNotSaveChanges': 'Could not save your changes.',
  'farmDetailsUpdated': 'Farm details updated',
  'landAcres': 'Land (acres)',
  'farmStockHowMany': 'Farm stock (how many)',
  'stockType': 'Stock type',
  'stockTypeHint': 'e.g. Cows, Beehives, Plants, Goats',
  'stockTypeHelper': 'Whatever your farm keeps or grows.',
  'invalidEmailPeriod': 'Please enter a valid email address.',

  // Browse / marketplace
  'searchProduce': 'Search produce',
  'filterByCategory': 'Filter by category',
  'allCategories': 'All categories',
  'farms': 'Farms',
  'noProduceFound': 'No produce found',
  'tryDifferentSearch': 'Try a different search or category.',
  'farmsAppearHere': 'Farms appear here once they list produce.',

  // Produce detail
  'farmerDetailsUnavailable': 'Farmer details are not available yet.',
  'orderSent': 'Order sent. The farmer will confirm it soon.',
  'sameProduceOther':
      'Same produce from other farmers. Choose who to buy from.',
  'noOtherFarmer': 'No other farmer is selling this right now.',
  'messageFarmer': 'Message farmer',
  'allTheStock': 'That is all the farmer has in stock.',
  'placeOrder': 'Place order',

  // Farm public profile
  'activeListings': 'Active listings',
  'owner': 'Owner',
  'produceFromFarm': 'Produce from this farm',
  'noActiveListings': 'No active listings right now.',

  // Business profile
  'contact': 'Contact',
  'address': 'Address',
  'order': 'Order',
  'ongoing': 'Ongoing',
  'buyingActivity': 'Buying activity',
  'editShopDetails': 'Edit shop details',
  'ownerName': 'Owner name',
  'contactNumber': 'Contact number',
  'yourShop': 'Your shop',
  'businessBuyer': 'Business buyer',
  'addShopAddress': 'Add your shop address',
  'buyingFresh': 'Buying fresh produce straight from local farmers.',
  'editShop': 'Edit shop',
  'totalOrders': 'Total orders',
  'shopInformation': 'Shop information',
  'noOrdersYetBrowse':
      'No orders yet. Browse produce and place your first order.',
  'recentOrders': 'Recent orders',
  'contactDetails': 'Contact details',
  'contactDetailsSubtitle': 'Keep these up to date so farmers can reach you.',
  'bannerKicker': 'BUYING BETTER, TOGETHER',
  'bannerTitle': 'Straight from\nlocal farms.',
  'chatOptions': 'Chat options',
  'reportUser': 'Report user',
  'reportUserUnavailable': 'This profile cannot be reported right now.',
  'reportingProfileName': 'Reporting {name}',
  'reportPrivacyNote': 'Your report and selected evidence will be sent privately to DOKO admins for review. Chat messages are not attached.',
  'reportReason': 'Reason for report',
  'reportReasonScam': 'Scam or fraud',
  'reportReasonFake': 'Fake profile',
  'reportReasonPayment': 'Payment issues',
  'reportReasonHarassment': 'Harassment',
  'reportReasonOther': 'Other',
  'reportExplanation': 'Explanation',
  'reportExplanationHint': 'Describe what happened (at least 10 characters).',
  'reportExplanationValidation': 'Please enter 10–2000 characters.',
  'reportEvidence': 'Evidence photos',
  'reportEvidenceHint':
      'Optional. Select 1–5 JPG, PNG, or WebP images (maximum 10 MB each).',
  'addPhoto': 'Add photos',
  'reportInvalidPhotoType': 'Only JPG, JPEG, PNG, or WebP photos are allowed.',
  'reportPhotoTooLarge': 'Each evidence photo must be 10 MB or smaller.',
  'reportPhotoPickerError': 'Could not choose photos. Please try again.',
  'submitReport': 'Submit report',
  'reportSubmitted': 'Report submitted',
  'reportSubmittedDescription':
      'Thank you. DOKO admins will review your report and selected evidence.',
  'reportSubmitError': 'Could not submit the report. Please try again.',
  'emailExample': 'you@example.com',
  'businessName': 'Business name',
  'selectBusinessType': 'Select a business type',
  'businessTypeShop': 'Shop',
  'businessTypeRestaurant': 'Restaurant',
  'businessTypeWholesale': 'Wholesale',
  'businessTypeRetail': 'Retail',
  'other': 'Other',
  'farmProductionName': 'Farm or production business name',
  'farmNameExample': 'e.g. Green Valley Farm',
  'businessAddress': 'Business address',
  'districtExample': 'e.g. Lalitpur',
  'productsProduced': 'Products produced',
  'productsExample': 'e.g. tomatoes, honey, tea',
  'productCategories': 'Product categories',
  'categoriesExample': 'e.g. vegetables, fruit, spices',
  'farmDescription': 'Farm or production description',
  'farmDescriptionHint': 'Tell buyers about your farm or products',
  'productsInterestedIn': 'Products interested in purchasing',
  'productsInterestedExample': 'e.g. seasonal vegetables, honey, tea',
  'businessDescription': 'Business description',
  'businessDescriptionHint': 'Tell suppliers about your business',
  'profileImageOptional': 'Profile image (optional)',
  'businessImageOptional': 'Business image (optional)',
  'chooseImage': 'Choose image',
  'changeImage': 'Change image',
  'createProfile': 'Create profile',
  'profileReadyBusiness': 'Your Business profile is ready.',
  'profileReadyFarmer': 'Your Farmer profile is ready.',
  'invalidCredentials': 'Incorrect email/username or password.',
  'sessionExpired': 'Your session has expired. Please log in again.',
  'tooManyAttempts': 'Too many attempts. Please wait a little and try again.',
  'serverError': 'The server ran into a problem. Please try again.',
  'serverTimeout': 'The server took too long to respond. Please try again.',
  'imagePickerError': 'Could not select an image. Please try again.',
  'description': 'Description',
  'chatIntro': 'Discuss produce, orders, and delivery directly.',
  'noConversationsYet': 'No conversations yet',
  'noConversationsHint':
      'Open an order or a product and tap Message to start chatting.',
  'startConversation': 'Start the conversation',
  'startConversationHint': 'Send a message about price, quantity, or delivery.',
  'writeMessage': 'Write a message...',
  'online': 'Online',
  'offline': 'Offline',
  'connecting': 'Connecting...',
  'generalChat': 'General chat',
  'noMessagesYet': 'No messages yet',
  'you': 'You',
  'profileUpdated': 'Profile updated',
  'logoutConfirmTitle': 'Log out?',
  'logoutConfirmBody': 'You will need to log in again to use Doko.',
  'notificationOrderReceivedBody': 'A new order has been received.',
  'notificationOrderAcceptedBody': '{name} accepted your order.',
  'notificationOrderRejectedBody': '{name} declined your order.',
  'notificationOrderCompletedBody': '{name} marked the order as received.',
  'notificationOrderCancelledBody': '{name} cancelled the order.',
  'notificationOrderStatusBody': 'The order status was updated.',
  'someone': 'Someone',
  'accountAlreadyExists': 'An account with these details already exists.',
  'chatConnectionUnavailable': 'Could not open the chat connection.',
  'chatConnectionRetrying': 'Chat connection failed. Retrying...',
  'chatConnectionLost': 'Chat connection lost. Reconnecting...',
  'notificationConnectionUnavailable':
      'Could not open the notification connection.',
  'notificationConnectionRetrying':
      'Notification connection failed. Retrying...',
  'notificationsUnavailable':
      'You cannot receive notifications for this account.',
  'messageSendFailed': 'Message could not be sent. Please try again.',
  'listingUpdateFailed': 'Could not update this listing.',
  'couldNotLoadProduce': 'Could not load produce.',
  'couldNotLoadYourProduce': 'Could not load your produce.',
  'couldNotLoadYourOrders': 'Could not load your orders.',
  'couldNotLoadIncomingOrders': 'Could not load incoming orders.',
  'couldNotLoadNotifications': 'Could not load your notifications.',
  'couldNotUpdateNotification': 'Could not update the notification.',
  'couldNotMarkNotificationsRead': 'Could not mark notifications as read.',
  'couldNotLoadConversation': 'Could not load this conversation.',
  'couldNotLoadProfile': 'Could not load your profile.',
  'couldNotLoadOrder': 'Could not load this order.',
  'couldNotLoadMessages': 'Could not load your messages.',
  'serverUnreachable': "Can't reach the server. Check that the backend is running and your device can reach it.",
  'chooseProfileRole': 'Choose the profile that best describes your work.',
};

// ---------------------------------------------------------------------------
// Nepali
// ---------------------------------------------------------------------------
const Map<String, String> _ne = {
  // App-wide
  'appName': 'Doko',
  'appTagline': 'हरेक बिहान, खेतबाट सिधै तपाईंको पसलसम्म ताजा',
  'languageEnglish': 'English',
  'languageNepali': 'नेपाली',

  // Common / shared
  'save': 'सुरक्षित गर्नुहोस्',
  'cancel': 'रद्द गर्नुहोस्',
  'back': 'पछाडि',
  'viewAll': 'सबै हेर्नुहोस्',
  'viewOrder': 'अर्डर हेर्नुहोस्',
  'manage': 'व्यवस्थापन',
  'seeAll': 'सबै हेर्नुहोस्',
  'loading': 'लोड हुँदैछ...',
  'tryAgain': 'पुनः प्रयास गर्नुहोस्',
  'somethingWentWrong': 'केही गलत भयो। कृपया पुनः प्रयास गर्नुहोस्।',
  'noInternetConnection': 'इन्टरनेट जडान छैन',
  'continueLabel': 'जारी राख्नुहोस्',
  'delete': 'मेटाउनुहोस्',
  'edit': 'सम्पादन',
  'close': 'बन्द गर्नुहोस्',
  'retry': 'पुनः प्रयास',
  'or': 'वा',
  'optional': 'वैकल्पिक',
  'required': 'आवश्यक',
  'none': 'कुनै छैन',
  'yes': 'हो',
  'no': 'होइन',

  // Auth: welcome
  'login': 'लग इन',
  'register': 'दर्ता गर्नुहोस्',

  // Auth: role selection
  'chooseRole': 'तपाईंले Doko कसरी प्रयोग गर्नुहुन्छ?',
  'roleShopOwner': 'मेरो पसल छ',
  'roleShopOwnerSubtitle': 'स्थानीय खेतबाट सिधै ताजा किन्नुहोस्',
  'roleFarmer': 'म किसान हुँ',
  'roleFarmerSubtitle': 'आफ्नो उत्पादन नजिकैका पसलहरूलाई बेच्नुहोस्',
  'continueAsShopOwner': 'पसल मालिकको रूपमा जारी राख्नुहोस्',
  'continueAsFarmer': 'किसानको रूपमा जारी राख्नुहोस्',
  'roleHeadline': 'राम्रो खेत।\nतपाईंले सोचेभन्दा नजिक।',
  'roleSubtitle': 'स्थानीय किसान। स्थानीय पसल। उचित मूल्य। ताजा उत्पादन।',
  'grownNearSharedFair': 'नजिक उमारिएको। निष्पक्ष साझा।',
  'fromFarmsAroundYou': 'तपाईं वरपरका खेतहरूबाट',
  'alreadyPartOfDoko': 'पहिले नै doko मा हुनुहुन्छ? ',
  'signIn': 'साइन इन',

  // Auth: login
  'welcomeBack': 'फेरि स्वागत छ।',
  'welcomeBackSubtitle': 'तपाईंको अर्को ताजा सम्पर्क यहीँ छ।',
  'usernameOrEmail': 'प्रयोगकर्ता नाम/इमेल',
  'password': 'पासवर्ड',
  'rememberMe': 'मलाई सम्झनुहोस्',
  'forgotPassword': 'पासवर्ड बिर्सनुभयो?',
  'newToDoko': 'Doko मा नयाँ हुनुहुन्छ?',
  'createAccount': 'खाता बनाउनुहोस्',
  'alreadyHaveAccount': 'पहिले नै खाता छ?',
  'loginEmailHint': 'तपाईंले दर्ता गर्नुभएको इमेल',
  'signInWithGoogle': 'Google बाट साइन इन गर्नुहोस्',
  'signInWithApple': 'Apple बाट साइन इन गर्नुहोस्',
  'dontHaveAccount': 'खाता छैन? ',

  // Auth: registration
  'help': 'सहयोग',
  'joinCommunityLabel': 'आफ्नो स्थानीय खाद्य समुदायमा सामेल हुनुहोस्',
  'grownLocallyLabel': 'तपाईंले उमार्नुभएको। स्थानीय रूपमा साझा गरिएको।',
  'shopOwnerRegisterTitle': 'तपाईंको पसलको लागि ताजा सुरुवात।',
  'shopOwnerRegisterSubtitle':
      'ताजा किन्नुहोस्, स्थानीय किन्नुहोस्। नजिकैका किसानसँग सिधै जोडिनुहोस्।',
  'farmerRegisterTitle': 'तपाईंको खेत अझ टाढा फैलियोस्।',
  'farmerRegisterSubtitle':
      'स्थानीय पसलहरूलाई सिधै बेच्नुहोस्। कम बिचौलिया, राम्रो प्रतिफल।',
  'fullName': 'पूरा नाम',
  'shopName': 'पसलको नाम',
  'farmName': 'खेतको नाम',
  'mobileNumber': 'मोबाइल नम्बर',
  'shopAddress': 'पसलको ठेगाना',
  'farmLocation': 'खेतको स्थान',
  'whatDoYouGrow': 'तपाईं के उमार्नुहुन्छ?',
  'createPassword': 'पासवर्ड बनाउनुहोस्',
  'confirmPassword': 'पासवर्ड पुष्टि गर्नुहोस्',
  'passwordHint': 'कम्तीमा ८ अक्षर प्रयोग गर्नुहोस्, एउटा अंक सहित',
  'agreeToTerms': 'म Doko का सेवाका सर्तहरू र गोपनीयता नीतिसँग सहमत छु',
  'createShopAccount': 'पसल खाता बनाउनुहोस्',
  'createFarmAccount': 'खेत खाता बनाउनुहोस्',

  // Marketplace (shop owner)
  'goodMorning': 'शुभ बिहानी',
  'searchProduceOrFarmers': 'उत्पादन वा किसान खोज्नुहोस्',
  'allProduce': 'सबै उत्पादन',
  'vegetables': 'तरकारी',
  'fruits': 'फलफूल',
  'freshFromNearbyFarms': 'नजिकैका खेतबाट ताजा',
  'comparePrices': 'स्थानीय किसानको तुलना गर्नुहोस्',
  'yourQuantity': 'तपाईंको मात्रा',
  'addToCart': 'कार्टमा थप्नुहोस्',
  'minimumOrder': 'न्यूनतम अर्डर',

  // Orders
  'orderConfirmed': 'अर्डर पुष्टि भयो',
  'freshnessOnItsWay': 'ताजापन बाटोमा छ।',
  'yourOrder': 'तपाईंको अर्डर',
  'produceSubtotal': 'उत्पादन उप-योग',
  'farmDelivery': 'खेत डेलिभरी',
  'payOnDelivery': 'डेलिभरीमा भुक्तानी',
  'paymentArrangement': 'भुक्तानीको व्यवस्था',
  'cashAfterDelivery': 'डेलिभरीपछि नगद भुक्तानी।',
  'onlinePaymentThroughChat': 'अनलाइन भुक्तानीको व्यवस्था डोको च्याटबाट मात्र गर्नुहोस्। डोकोले भुक्तानी प्रक्रिया गर्दैन।',
  'arrangeOnlinePayment': 'च्याटमा अनलाइन भुक्तानी मिलाउनुहोस्',
  'repeatThisOrder': 'यो अर्डर दोहोर्याउनुहोस्',
  'viewMyOrders': 'मेरा अर्डर हेर्नुहोस्',
  'myOrders': 'मेरा अर्डर',
  'arrivingTomorrow': 'भोलि आइपुग्छ',
  'yourWeeklyEssentials': 'तपाईंका साप्ताहिक आवश्यकताहरू',
  'recentlyDelivered': 'हालै पुर्‍याइएको',
  'reorder': 'पुनः अर्डर',
  'skipNext': 'अर्को छोड्नुहोस्',
  'pauseOrder': 'अर्डर रोक्नुहोस्',

  // Order status labels
  'statusPending': 'पर्खाइमा',
  'statusConfirmed': 'पुष्टि भयो',
  'statusPacked': 'प्याक भयो',
  'statusInTransit': 'बाटोमा',
  'statusDelivered': 'पुर्‍याइयो',
  'statusDeclined': 'अस्वीकार गरियो',
  'statusUnknown': 'अज्ञात',

  // Farmer: profile & dashboard
  'meetYourFarmer': 'तपाईंको किसानलाई भेट्नुहोस्',
  'followFarm': 'खेत पछ्याउनुहोस्',
  'following': 'पछ्याइरहेको',
  'message': 'सन्देश',
  'fromTheFarm': 'खेतबाट',
  'allUpdates': 'सबै अपडेट',
  'seasonalListings': 'मौसमी सूचीहरू',
  'hello': 'नमस्ते',
  'confirmedSalesThisWeek': 'यो हप्ता पुष्टि भएका बिक्री',
  'readyForTomorrow': 'भोलिका लागि तयार',
  'startPacking': 'प्याक गर्न सुरु गर्नुहोस्',
  'addProduceListing': 'उत्पादन सूची थप्नुहोस्',

  // Farmer: produce inventory & listing form
  'myProduce': 'मेरो उत्पादन',
  'editProduce': 'उत्पादन सम्पादन गर्नुहोस्',
  'produceName': 'उत्पादनको नाम',
  'priceRs': 'मूल्य (रु)',
  'unit': 'इकाई',
  'expectedStockKg': 'अपेक्षित स्टक (किलो)',
  'minimumOrderKg': 'न्यूनतम अर्डर (किलो)',
  'availability': 'उपलब्धता',
  'availableNow': 'अहिले उपलब्ध',
  'preOrder': 'पूर्व-अर्डर',
  'unavailable': 'उपलब्ध छैन',
  'markAsSurplus': 'अधिक उत्पादनको रूपमा चिन्ह लगाउनुहोस्',
  'notesForShopOwners': 'पसल मालिकहरूका लागि टिप्पणी',
  'saveChanges': 'परिवर्तन सुरक्षित गर्नुहोस्',
  'addProduce': 'उत्पादन थप्नुहोस्',

  // Farmer: incoming orders
  'incomingOrders': 'आउँदै गरेका अर्डरहरू',
  'accept': 'स्वीकार गर्नुहोस्',
  'acceptOrder': 'अर्डर स्वीकार गर्नुहोस्',
  'acceptPreOrder': 'पूर्व-अर्डर स्वीकार गर्नुहोस्',
  'decline': 'अस्वीकार गर्नुहोस्',
  'markAsPacked': 'प्याक भएको रूपमा चिन्ह लगाउनुहोस्',

  // Account (shared + role-specific)
  'myAccount': 'मेरो खाता',
  'myFarm': 'मेरो खेत',
  'editProfile': 'प्रोफाइल सम्पादन गर्नुहोस्',
  'ordersPlaced': 'राखिएका अर्डरहरू',
  'farmsFollowed': 'पछ्याइएका खेतहरू',
  'repeatOrders': 'दोहोरिने अर्डरहरू',
  'followedFarms': 'पछ्याइएका खेतहरू',
  'deliveryAddresses': 'डेलिभरी ठेगानाहरू',
  'notificationsAndPreferences': 'सूचनाहरू र प्राथमिकताहरू',
  'helpAndSupport': 'सहयोग र समर्थन',
  'logOut': 'लग आउट',
  'paymentsAndEarnings': 'भुक्तानी र कमाई',

  // Validation
  'fieldRequired': 'यो फाँट आवश्यक छ',
  'fillAllRequiredFields': 'कृपया सबै आवश्यक फाँटहरू भर्नुहोस्',
  'invalidPhoneNumber': 'कृपया मान्य फोन नम्बर प्रविष्ट गर्नुहोस्',
  'passwordTooShort': 'पासवर्ड कम्तीमा ८ अक्षरको हुनुपर्छ',
  'passwordsDoNotMatch': 'पासवर्डहरू मेल खाँदैनन्',
  'enterValidQuantity': 'कृपया मान्य मात्रा प्रविष्ट गर्नुहोस्',
  'priceCannotBeNegative': 'मूल्य ऋणात्मक हुन सक्दैन',
  'mustAgreeToTerms': 'जारी राख्न तपाईंले सेवाका सर्तहरूसँग सहमत हुनुपर्छ',

  // Registration extras
  'email': 'इमेल',
  'fullNameHint': 'तपाईंको पूरा नाम',
  'businessType': 'व्यवसायको प्रकार',
  'shopNameHint': 'जस्तै: माया फ्रेस स्टोर',
  'businessTypeHint': 'जस्तै: किराना, रेस्टुरेन्ट, होटल',
  'shopAddressHint': 'क्षेत्र, नगरपालिका वा सहर',
  'farmLocationHint': 'गाउँ वा नगरपालिका',
  'district': 'जिल्ला',
  'districtHint': 'जस्तै: ललितपुर',
  'reenterPassword': 'आफ्नो पासवर्ड पुनः प्रविष्ट गर्नुहोस्',
  'shopOwner': 'पसल मालिक',
  'farmer': 'किसान',
  'business': 'व्यवसाय',
  'farmerProfile': 'किसान प्रोफाइल',
  'shopProfile': 'पसल प्रोफाइल',
  'noDetailsAvailable': 'सार्वजनिक विवरण उपलब्ध छैन।',
  'invalidEmail': 'कृपया मान्य इमेल ठेगाना प्रविष्ट गर्नुहोस्',
  'registerBusinessSuccess':
      'व्यवसायको रूपमा सफलतापूर्वक दर्ता भयो! कृपया लग इन गर्नुहोस्।',
  'registerFarmerSuccess':
      'किसानको रूपमा सफलतापूर्वक दर्ता भयो! कृपया लग इन गर्नुहोस्।',
  'iAgreeToDoko': 'म Doko का ',
  'termsOfService': 'सेवाका सर्तहरू',
  'andConnector': ' र ',
  'privacyPolicy': 'गोपनीयता नीति',

  // Navigation & shared screen labels
  'home': 'गृह',
  'products': 'उत्पादन',
  'orders': 'अर्डर',
  'messages': 'सन्देश',
  'notifications': 'सूचनाहरू',
  'markAllRead': 'सबै पढेको चिन्ह लगाउनुहोस्',
  'notificationsEmptyTitle': 'अझै कुनै सूचना छैन',
  'notificationsEmptySubtitle': 'अर्डर र सन्देशका अपडेटहरू यहाँ देखिनेछन्।',
  'notificationsAllRead': 'सबै सूचनाहरू पढेको रूपमा चिन्ह लगाइयो',
  'profile': 'प्रोफाइल',
  'overview': 'सारांश',
  'readyForDelivery': 'डेलिभरीका लागि तयार',
  'viewOrders': 'अर्डर हेर्नुहोस्',
  'yourProduce': 'तपाईंको उत्पादन',
  'noProduceListed': 'तपाईंले अझै कुनै उत्पादन सूचीबद्ध गर्नुभएको छैन।',
  'confirmedSales': 'पुष्टि भएका बिक्री',
  'activeOrders': 'सक्रिय अर्डर',
  'liveListings': 'प्रत्यक्ष सूचीहरू',
  'completedOrders': 'सम्पन्न अर्डरहरू',
  'accepted': 'स्वीकृत',
  'noAcceptedOrders': 'अहिले डेलिभरी गर्न स्वीकृत अर्डर छैन।',
  'noOrdersWaiting': 'पर्खाइमा कुनै अर्डर छैन',
  'tapToReview': 'समीक्षा गर्न र स्वीकार गर्न ट्याप गर्नुहोस्',
  'allCaughtUp': 'तपाईं सबै सक्नुभयो',
  'there': 'तपाईं',
  'deleteProductTitle': 'उत्पादन मेटाउने हो?',
  'productActions': 'उत्पादन कार्यहरू',
  'editProduct': 'उत्पादन सम्पादन गर्नुहोस्',
  'deleteProduct': 'उत्पादन मेटाउनुहोस्',
  'active': 'सक्रिय',
  'inactive': 'निष्क्रिय',

  // Marketplace & business orders
  'browse': 'ब्राउज',
  'farmers': 'किसानहरू',
  'account': 'खाता',
  'freshProduceForYou': 'तपाईंका लागि ताजा उत्पादन',
  'farmsNearYou': 'तपाईं नजिकका खेतहरू',
  'loadingProduce': 'उत्पादन लोड हुँदैछ...',
  'noProduceListedYet': 'अझै कुनै उत्पादन सूचीबद्ध गरिएको छैन',
  'noFarmsYet': 'अझै कुनै खेत छैन',
  'refresh': 'रिफ्रेस',
  'all': 'सबै',
  'pending': 'पर्खाइमा',
  'confirmed': 'पुष्टि भयो',
  'history': 'इतिहास',
  'noOrdersHere': 'यहाँ कुनै अर्डर छैन',
  'ordersAppearHere': 'तपाईंले गर्नुभएका अर्डरहरू यहाँ देखिने छन्।',
  'confirmedByFarmer': 'किसानले पुष्टि गर्नुभयो',
  'received': 'प्राप्त भयो',
  'declinedByFarmer': 'किसानले अस्वीकार गर्नुभयो',
  'cancelledInfo': 'रद्द गरियो',
  'awaitingConfirmation': 'पुष्टिको प्रतीक्षामा',
  'cancelThisOrder': 'यो अर्डर रद्द गर्ने हो?',
  'keepIt': 'राख्नुहोस्',
  'cancelOrder': 'अर्डर रद्द गर्नुहोस्',
  'orderCancelled': 'अर्डर रद्द गरियो',
  'produce': 'उत्पादन',
  'quantity': 'मात्रा',
  'price': 'मूल्य',
  'total': 'जम्मा',
  'status': 'स्थिति',
  'placed': 'राखिएको',
  'note': 'टिप्पणी',
  'viewDetails': 'विवरण हेर्नुहोस्',
  'markedAsReceived': 'प्राप्त भएको रूपमा चिन्ह लगाइयो',
  'statusCancelled': 'रद्द गरियो',
  'statusCompleted': 'सम्पन्न',
  'justNow': 'भर्खरै',

  // Produce inventory
  'visible': 'देखिने',
  'hidden': 'लुकाइएको',
  'noListingsHere': 'यहाँ अझै कुनै सूची छैन',
  'tapAddListingToSell':
      '"उत्पादन सूची थप्नुहोस्" मा ट्याप गरी आफ्नो उत्पादन बेच्नुहोस्।',
  'listingHidden': 'सूची पसलहरूबाट लुकाइयो',
  'listingVisible': 'सूची अब देखिन्छ',
  'deleteListingTitle': 'सूची मेटाउने हो?',
  'listingDeleted': 'सूची मेटाइयो',
  'listingActions': 'सूची कार्यहरू',
  'editListing': 'सूची सम्पादन गर्नुहोस्',
  'hideFromShops': 'पसलहरूबाट लुकाउनुहोस्',
  'showToShops': 'पसलहरूलाई देखाउनुहोस्',

  // Add / edit produce
  'cat_wheat': 'गहुँ',
  'cat_rice': 'धान',
  'cat_maize': 'मकै',
  'cat_soybean': 'भटमास',
  'cat_other': 'अन्य (तरकारी, फलफूल...)',
  'enterQuantityAndUnit': 'मात्रा र इकाई प्रविष्ट गर्नुहोस्',
  'imageInvalidFormat': 'कृपया JPG, JPEG वा PNG छवि छान्नुहोस्।',
  'imageTooLarge': 'छवि धेरै ठूलो छ। कृपया ५ MB भन्दा कमको छान्नुहोस्।',
  'cameraPermissionError': 'क्यामेरा खोल्न सकिएन। कृपया क्यामेरा पहुँच अनुमति दिनुहोस् र पुनः प्रयास गर्नुहोस्।',
  'galleryPermissionError': 'ग्यालरी खोल्न सकिएन। कृपया फोटो पहुँच अनुमति दिनुहोस् र पुनः प्रयास गर्नुहोस्।',
  'cameraError': 'फोटो लिन सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
  'galleryError': 'फोटो छान्न सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
  'changeProfilePicture': 'प्रोफाइल तस्बिर परिवर्तन गर्नुहोस्',
  'changeCoverImage': 'कभर तस्बिर परिवर्तन गर्नुहोस्',
  'profilePictureUpdated': 'प्रोफाइल तस्बिर अद्यावधिक भयो',
  'coverImageUpdated': 'कभर तस्बिर अद्यावधिक भयो',
  'profilePictureRemoved': 'प्रोफाइल तस्बिर हटाइयो',
  'coverImageRemoved': 'कभर तस्बिर हटाइयो',
  'couldNotUpdateImage':
      'तस्बिर अद्यावधिक गर्न सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
  'removeProfilePictureTitle': 'प्रोफाइल तस्बिर हटाउने हो?',
  'removeCoverImageTitle': 'कभर तस्बिर हटाउने हो?',
  'removeImageBody': 'तपाईं जुनसुकै बेला नयाँ थप्न सक्नुहुन्छ।',
  'priceGreaterThanZero': 'कृपया शून्यभन्दा बढी मूल्य प्रविष्ट गर्नुहोस्',
  'listingUpdated': 'सूची अद्यावधिक भयो',
  'listingAdded': 'सूची थपियो',
  'deleteThisListingTitle': 'यो सूची मेटाउने हो?',
  'deleteListingHint': 'यसका अर्डरहरू पहिले नै छन् भने यसलाई लुकाउनुहोस्।',
  'productPhoto': 'उत्पादनको फोटो',
  'photoHint': 'पसलहरूलाई तपाईं के बेच्दै हुनुहुन्छ भन्ने थाहा हुने स्पष्ट फोटो थप्नुहोस्।',
  'chooseFromGallery': 'ग्यालरीबाट छान्नुहोस्',
  'takePhoto': 'फोटो लिनुहोस्',
  'removePhoto': 'फोटो हटाउनुहोस्',
  'photoFormatNote': 'JPG, JPEG वा PNG। अधिकतम ५ MB।',
  'noPhotoSelected': 'कुनै उत्पादन फोटो छानिएको छैन',
  'category': 'श्रेणी',
  'whatIsIt': 'यो के हो?',
  'whatIsItHint': 'जस्तै: गोलभेडा',
  'quantityAvailable': 'उपलब्ध मात्रा',
  'unitHint': 'जस्तै: क्रेट',
  'pricePerUnitRs': 'प्रति इकाई मूल्य (रु)',
  'location': 'स्थान',
  'locationHint': 'गाउँ, नगरपालिका वा जिल्ला',
  'notesHint': 'वैकल्पिक: कसरी उमारियो, कहिले टिपियो...',
  'visibleToShops': 'पसलहरूलाई देखिने',
  'visibleToShopsHint': 'मेटाउनु बिना यो सूची लुकाउन बन्द गर्नुहोस्।',
  'produceNameHint': 'जस्तै: ताजा गोलभेडा',

  // Incoming orders (farmer)
  'closed': 'बन्द',
  'newOrdersFromShops': 'पसलहरूबाट नयाँ अर्डरहरू यहाँ देखिने छन्।',
  'orderAccepted': 'अर्डर स्वीकार गरियो',
  'orderDeclined': 'अर्डर अस्वीकार गरियो',
  'shopDetailsUnavailable': 'पसलको विवरण अझै उपलब्ध छैन।',
  'couldNotStartConversation': 'कुराकानी सुरु गर्न सकिएन।',
  'newOrder': 'नयाँ अर्डर',
  'waitingForShopConfirm':
      'पसलले उत्पादन प्राप्त गरेको पुष्टि गर्ने प्रतीक्षामा।',
  'messageShop': 'पसललाई सन्देश',

  // Farm profile
  'acres': 'एकर',
  'addYourName': 'आफ्नो नाम थप्नुहोस्',
  'addFarmLocation': 'आफ्नो खेतको स्थान थप्नुहोस्',
  'editName': 'नाम सम्पादन गर्नुहोस्',
  'land': 'जग्गा',
  'farmStock': 'खेतको पशुधन',
  'manageYourFarm': 'आफ्नो खेत व्यवस्थापन गर्नुहोस्',
  'editDetailsLocation': 'विवरण र स्थान सम्पादन गर्नुहोस्',
  'ongoingOrders': 'चालु अर्डरहरू',
  'farmDetails': 'खेतको विवरण',
  'farmDetailsSubtitle': 'व्यवसायहरूले तपाईंको खेत यसरी देख्छन्।',
  'phone': 'फोन',
  'enterYourName': 'कृपया आफ्नो नाम प्रविष्ट गर्नुहोस्।',
  'nameUpdated': 'नाम अद्यावधिक भयो',
  'couldNotSaveName': 'तपाईंको नाम सुरक्षित गर्न सकिएन।',
  'editYourName': 'आफ्नो नाम सम्पादन गर्नुहोस्',
  'saveName': 'नाम सुरक्षित गर्नुहोस्',
  'landMustBeNumber': 'जग्गा संख्या हुनुपर्छ, जस्तै ११० वा २.५।',
  'stockMustBeWhole': 'खेतको पशुधन पूर्ण संख्या हुनुपर्छ, जस्तै ४।',
  'stock': 'पशुधन',
  'couldNotSaveChanges': 'तपाईंका परिवर्तनहरू सुरक्षित गर्न सकिएन।',
  'farmDetailsUpdated': 'खेतको विवरण अद्यावधिक भयो',
  'landAcres': 'जग्गा (एकर)',
  'farmStockHowMany': 'खेतको पशुधन (कति)',
  'stockType': 'पशुधनको प्रकार',
  'stockTypeHint': 'जस्तै: गाई, मौरी, बिरुवा, बाख्रा',
  'stockTypeHelper': 'तपाईंको खेतले पाल्ने वा उमार्ने जुनसुकै।',
  'invalidEmailPeriod': 'कृपया मान्य इमेल ठेगाना प्रविष्ट गर्नुहोस्।',

  // Browse / marketplace
  'searchProduce': 'उत्पादन खोज्नुहोस्',
  'filterByCategory': 'कोटिअनुसार फिल्टर गर्नुहोस्',
  'allCategories': 'सबै कोटिहरू',
  'farms': 'खेतहरू',
  'noProduceFound': 'कुनै उत्पादन भेटिएन',
  'tryDifferentSearch': 'अर्को खोज वा कोटि प्रयास गर्नुहोस्।',
  'farmsAppearHere': 'खेतहरूले उत्पादन सूचीबद्ध गरेपछि यहाँ देखिने छन्।',

  // Produce detail
  'farmerDetailsUnavailable': 'किसानको विवरण अझै उपलब्ध छैन।',
  'orderSent': 'अर्डर पठाइयो। किसानले चाँडै पुष्टि गर्नुहुनेछ।',
  'sameProduceOther': 'अन्य किसानहरूबाट उही उत्पादन। कसबाट किन्ने छान्नुहोस्।',
  'noOtherFarmer': 'अहिले अरू कुनै किसानले यो बेचिरहेको छैन।',
  'messageFarmer': 'किसानलाई सन्देश',
  'allTheStock': 'किसानसँग यति नै मात्र स्टक छ।',
  'placeOrder': 'अर्डर गर्नुहोस्',

  // Farm public profile
  'activeListings': 'सक्रिय सूचीहरू',
  'owner': 'मालिक',
  'produceFromFarm': 'यो खेतको उत्पादन',
  'noActiveListings': 'अहिले कुनै सक्रिय सूची छैन।',

  // Business profile
  'contact': 'सम्पर्क',
  'address': 'ठेगाना',
  'order': 'अर्डर',
  'ongoing': 'चालु',
  'buyingActivity': 'खरिद गतिविधि',
  'editShopDetails': 'पसलको विवरण सम्पादन गर्नुहोस्',
  'ownerName': 'मालिकको नाम',
  'contactNumber': 'सम्पर्क नम्बर',
  'yourShop': 'तपाईंको पसल',
  'businessBuyer': 'व्यवसायी खरिदकर्ता',
  'addShopAddress': 'आफ्नो पसलको ठेगाना थप्नुहोस्',
  'buyingFresh': 'स्थानीय किसानबाट सिधै ताजा उत्पादन खरिद गर्दै।',
  'editShop': 'पसल सम्पादन गर्नुहोस्',
  'totalOrders': 'कुल अर्डर',
  'shopInformation': 'पसलको जानकारी',
  'noOrdersYetBrowse':
      'अझै कुनै अर्डर छैन। उत्पादन हेर्नुहोस् र पहिलो अर्डर गर्नुहोस्।',
  'recentOrders': 'हालका अर्डरहरू',
  'contactDetails': 'सम्पर्क विवरण',
  'contactDetailsSubtitle':
      'किसानहरूले तपाईंलाई सम्पर्क गर्न सकोस् भनेर यी अद्यावधिक राख्नुहोस्।',
  'bannerKicker': 'राम्रोसँग किनमेल, सँगै',
  'bannerTitle': 'सिधै\nस्थानीय खेतबाट।',
  'chatOptions': 'च्याट विकल्पहरू',
  'reportUser': 'प्रयोगकर्ता रिपोर्ट गर्नुहोस्',
  'reportUserUnavailable': 'यो प्रोफाइल अहिले रिपोर्ट गर्न सकिँदैन।',
  'reportingProfileName': '{name} लाई रिपोर्ट गर्दै',
  'reportPrivacyNote': 'तपाईंको रिपोर्ट र छानिएका प्रमाणहरू DOKO प्रशासकलाई निजी रूपमा समीक्षा गर्न पठाइनेछ। च्याट सन्देशहरू संलग्न गरिँदैनन्।',
  'reportReason': 'रिपोर्टको कारण',
  'reportReasonScam': 'ठगी वा धोखाधडी',
  'reportReasonFake': 'नक्कली प्रोफाइल',
  'reportReasonPayment': 'भुक्तानी समस्या',
  'reportReasonHarassment': 'दुव्र्यवहार',
  'reportReasonOther': 'अन्य',
  'reportExplanation': 'विवरण',
  'reportExplanationHint': 'के भयो वर्णन गर्नुहोस् (कम्तीमा १० अक्षर)।',
  'reportExplanationValidation': 'कृपया १०–२००० अक्षर लेख्नुहोस्।',
  'reportEvidence': 'प्रमाणका फोटोहरू',
  'reportEvidenceHint': 'वैकल्पिक। १–५ JPG, PNG वा WebP तस्बिर छान्नुहोस् (प्रत्येक अधिकतम १० MB)।',
  'addPhoto': 'फोटो थप्नुहोस्',
  'reportInvalidPhotoType': 'JPG, JPEG, PNG वा WebP तस्बिर मात्र मान्य छन्।',
  'reportPhotoTooLarge': 'प्रत्येक प्रमाण फोटो १० MB वा कम हुनुपर्छ।',
  'reportPhotoPickerError': 'फोटो छान्न सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
  'submitReport': 'रिपोर्ट पठाउनुहोस्',
  'reportSubmitted': 'रिपोर्ट पठाइयो',
  'reportSubmittedDescription': 'धन्यवाद। DOKO प्रशासकले तपाईंको रिपोर्ट र छानिएका प्रमाणहरू समीक्षा गर्नुहुनेछ।',
  'reportSubmitError': 'रिपोर्ट पठाउन सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
  'emailExample': 'you@example.com',
  'businessName': 'व्यवसायको नाम',
  'selectBusinessType': 'व्यवसायको प्रकार छान्नुहोस्',
  'businessTypeShop': 'पसल',
  'businessTypeRestaurant': 'रेस्टुरेन्ट',
  'businessTypeWholesale': 'थोक',
  'businessTypeRetail': 'खुद्रा',
  'other': 'अन्य',
  'farmProductionName': 'खेत वा उत्पादन व्यवसायको नाम',
  'farmNameExample': 'जस्तै: हरियो उपत्यका फार्म',
  'businessAddress': 'व्यवसायको ठेगाना',
  'districtExample': 'जस्तै: ललितपुर',
  'productsProduced': 'उत्पादित वस्तुहरू',
  'productsExample': 'जस्तै: गोलभेडा, मह, चिया',
  'productCategories': 'उत्पादनका श्रेणीहरू',
  'categoriesExample': 'जस्तै: तरकारी, फलफूल, मसला',
  'farmDescription': 'खेत वा उत्पादनको विवरण',
  'farmDescriptionHint': 'खरिदकर्तालाई आफ्नो खेत वा उत्पादनबारे बताउनुहोस्',
  'productsInterestedIn': 'किन्न चाहेका उत्पादनहरू',
  'productsInterestedExample': 'जस्तै: मौसमी तरकारी, मह, चिया',
  'businessDescription': 'व्यवसायको विवरण',
  'businessDescriptionHint': 'आपूर्तिकर्तालाई आफ्नो व्यवसायबारे बताउनुहोस्',
  'profileImageOptional': 'प्रोफाइल तस्बिर (वैकल्पिक)',
  'businessImageOptional': 'व्यवसायको तस्बिर (वैकल्पिक)',
  'chooseImage': 'तस्बिर छान्नुहोस्',
  'changeImage': 'तस्बिर बदल्नुहोस्',
  'createProfile': 'प्रोफाइल बनाउनुहोस्',
  'profileReadyBusiness': 'तपाईंको व्यवसाय प्रोफाइल तयार भयो।',
  'profileReadyFarmer': 'तपाईंको किसान प्रोफाइल तयार भयो।',
  'invalidCredentials': 'इमेल/प्रयोगकर्ता नाम वा पासवर्ड गलत छ।',
  'sessionExpired': 'तपाईंको सत्र सकिएको छ। कृपया फेरि लग इन गर्नुहोस्।',
  'tooManyAttempts': 'धेरै प्रयास भए। केही समयपछि फेरि प्रयास गर्नुहोस्।',
  'serverError': 'सर्भरमा समस्या आयो। कृपया फेरि प्रयास गर्नुहोस्।',
  'serverTimeout': 'सर्भरबाट जवाफ आउन ढिलो भयो। कृपया फेरि प्रयास गर्नुहोस्।',
  'imagePickerError': 'तस्बिर छान्न सकिएन। कृपया फेरि प्रयास गर्नुहोस्।',
  'description': 'विवरण',
  'serverUnreachable': 'सर्भरमा पुग्न सकिएन। ब्याकइन्ड चलिरहेको र तपाईंको उपकरणबाट पहुँचयोग्य छ कि जाँच गर्नुहोस्।',
  'chooseProfileRole': 'तपाईंको कामसँग मिल्ने प्रोफाइल छान्नुहोस्।',
  'chatIntro': 'उत्पादन, अर्डर र डेलिभरीबारे सिधै कुराकानी गर्नुहोस्।',
  'noConversationsYet': 'अहिलेसम्म कुनै कुराकानी छैन',
  'noConversationsHint':
      'कुराकानी सुरु गर्न अर्डर वा उत्पादन खोल्नुहोस् र सन्देश थिच्नुहोस्।',
  'startConversation': 'कुराकानी सुरु गर्नुहोस्',
  'startConversationHint': 'मूल्य, मात्रा वा डेलिभरीबारे सन्देश पठाउनुहोस्।',
  'writeMessage': 'सन्देश लेख्नुहोस्...',
  'online': 'अनलाइन',
  'offline': 'अफलाइन',
  'connecting': 'जडान हुँदैछ...',
  'generalChat': 'सामान्य कुराकानी',
  'noMessagesYet': 'अहिलेसम्म कुनै सन्देश छैन',
  'you': 'तपाईं',
  'profileUpdated': 'प्रोफाइल अद्यावधिक भयो',
  'logoutConfirmTitle': 'लग आउट गर्ने हो?',
  'logoutConfirmBody': 'Doko प्रयोग गर्न फेरि लग इन गर्नुपर्नेछ।',
  'notificationOrderReceivedBody': 'नयाँ अर्डर प्राप्त भएको छ।',
  'notificationOrderAcceptedBody': '{name} ले तपाईंको अर्डर स्वीकार गर्नुभयो।',
  'notificationOrderRejectedBody': '{name} ले तपाईंको अर्डर अस्वीकार गर्नुभयो।',
  'notificationOrderCompletedBody':
      '{name} ले अर्डर प्राप्त भएको चिन्ह लगाउनुभयो।',
  'notificationOrderCancelledBody': '{name} ले अर्डर रद्द गर्नुभयो।',
  'notificationOrderStatusBody': 'अर्डरको स्थिति अद्यावधिक भयो।',
  'someone': 'कसैले',
  'accountAlreadyExists': 'यी विवरण भएको खाता पहिले नै छ।',
  'chatConnectionUnavailable': 'च्याट जडान खोल्न सकिएन।',
  'chatConnectionRetrying': 'च्याट जडान असफल भयो। पुनः प्रयास हुँदैछ...',
  'chatConnectionLost': 'च्याट जडान टुट्यो। पुनः जडान हुँदैछ...',
  'notificationConnectionUnavailable': 'सूचना जडान खोल्न सकिएन।',
  'notificationConnectionRetrying':
      'सूचना जडान असफल भयो। पुनः प्रयास हुँदैछ...',
  'notificationsUnavailable': 'यो खातामा सूचना प्राप्त गर्न सकिँदैन।',
  'messageSendFailed': 'सन्देश पठाउन सकिएन। कृपया पुनः प्रयास गर्नुहोस्।',
  'listingUpdateFailed': 'यो सूची अद्यावधिक गर्न सकिएन।',
  'couldNotLoadProduce': 'उत्पादन लोड गर्न सकिएन।',
  'couldNotLoadYourProduce': 'तपाईंका उत्पादन लोड गर्न सकिएन।',
  'couldNotLoadYourOrders': 'तपाईंका अर्डर लोड गर्न सकिएन।',
  'couldNotLoadIncomingOrders': 'आएका अर्डर लोड गर्न सकिएन।',
  'couldNotLoadNotifications': 'तपाईंका सूचनाहरू लोड गर्न सकिएन।',
  'couldNotUpdateNotification': 'सूचना अद्यावधिक गर्न सकिएन।',
  'couldNotMarkNotificationsRead': 'सूचनाहरू पढिएको भनेर चिन्ह लगाउन सकिएन।',
  'couldNotLoadConversation': 'यो कुराकानी लोड गर्न सकिएन।',
  'couldNotLoadProfile': 'तपाईंको प्रोफाइल लोड गर्न सकिएन।',
  'couldNotLoadOrder': 'यो अर्डर लोड गर्न सकिएन।',
  'couldNotLoadMessages': 'तपाईंका सन्देशहरू लोड गर्न सकिएन।',
};
