class AppStrings {
  static const String appName = 'BIIT Office Boy Management';
  static const String university = 'Barani Institute of Information Technology';
  // 👇 👇 👇 YEH LINE CHANGE KARO 👇 👇 👇
  //static const String baseUrl = 'http://192.168.1.4:5000';
  //static const String baseUrl = 'http://192.168.100.233:5000';
   
 //   static const String baseUrl = 'http://192.168.100.29:5000';
  //static const String baseUrl = 'http://192.168.100.16:5000';
static const String baseUrl = 'http://localhost:5000';

  // 👆 👆 👆 YEH LINE CHANGE KARO 👆 👆 👆
  
  //adb reverse tcp:5000 tcp:5000


  // Pehle tha: 'https://localhost:7094'
  // Ab kiya:   'http://192.168.1.4:5000'  👈 Tumhara PC IP

  // Login
  static const String login = 'Login';
  static const String name = 'Name';
  static const String password = 'Password';
  static const String enterName = 'Enter your name';
  static const String enterPassword = 'Enter your password';
  static const String invalidCredentials = 'Invalid name or password';

  // Roles
  static const String faculty = 'Faculty';
  static const String officeBoy = 'Office Boy';
  static const String supervisor = 'Supervisor';

  // Task status
  static const String pending = 'Pending';
  static const String completed = 'Completed';

  // Common
  static const String loading = 'Loading...';
  static const String error = 'Something went wrong';
  static const String retry = 'Retry';
  static const String submit = 'Submit';
  static const String cancel = 'Cancel';
  static const String logout = 'Logout';
  static const String noTasks = 'No tasks found';
}