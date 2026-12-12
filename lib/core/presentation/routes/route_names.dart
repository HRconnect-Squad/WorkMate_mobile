class RouteNames {
  RouteNames._();

  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/signup';

  // Onboarding
  static const String onboarding = '/';

  // Main App
  static const String homeScreen = '/home';
  static const String attendantScreen = '/attendant';
  static const String taskScreen = '/task';
  static const String expenseScreen = '/expense';
  static const String submitExpense = '/expense/submit';
  static const String leaveScreen = '/leave';
  static const String submitLeave = '/leave/submit';

  // Profile
  static const String profile = '/profile';
  static const String personalData = '/profile/personal-data';
  static const String payrollHistory = '/profile/payroll';
  static const String payrollDetails = '/profile/payroll/details';
  static const String officeAssets = '/profile/office-assets';

  //attendance
  static const String clockInMap = '/clock-in-map';
  static const String selfieCamera = '/selfie-camera';
  static const String confirmationScreen = '/confirmation';
  static const String attendanceDetails = '/attendance-details/:id';
  static const String attendanceDetailsName = 'attendanceDetails';
  // Chat
  static const String chatScreen = '/chat';
  static const String chatRoom = '/chat/room';

  // Error
  static const String notFound = '/404';

  //task
  static const String taskDetailScreen = '/task/detail';
  static const String taskDetail = 'taskDetail';

  static const List<String> _protectedRoutes = [
    homeScreen,
    attendantScreen,
    taskScreen,
    expenseScreen,
    leaveScreen,
    profile,
    chatScreen,
  ];

  static bool isProtectedRoute(String location) {
    return _protectedRoutes.any((route) => location.startsWith(route));
  }

  static bool isAuthRoute(String location) {
    return location == login || location == register;
  }

  static bool isOnboardingRoute(String location) {
    return location == onboarding;
  }

}