/// All hard-coded strings moved here
class AppStrings {
  AppStrings._();

  // Global
  static const appTitle = 'IMAGE DUPLICATION';
  static const govOf = 'Government Of';
  static const punjab = 'Punjab';
  static const or = 'or';

  // Login
static const String loginSubtitle = "LOGIN";
  static const String email = 'Email Address';
  static const String password = 'Password';
  static const String forgot = 'Forgot Password?';
  static const String needSignUp = 'Don\'t have an account? Sign Up';
  static const String loginTitle = 'IMAGE DUPLICATION';

  // Signup
  static const accountCreation = 'ACCOUNT CREATION';
  static const createPortal = 'Create your government portal account';
  static const firstName = 'First name';
  static const lastName = 'Last name';
  static const schoolName = 'School name';
  static const createPassword = 'Create Password';
  static const confirmPassword = 'Confirm Password';
  static const terms = 'I agree to the terms and conditions';
   static const login = 'Login';
  static const termsNote =
      'By creating an account, you agree to our government data protection policies.';
  static const createAccount = 'Create Account';
  static const needSignIn = 'Already have an account? Sign In';
  static const acceptTermsSnack = 'Please accept terms & conditions';

  // Forgot Password
static const forgotPasswordTitle = "Forgot Password";
  static const forgotPasswordSubtitle =
      "Enter your email and we will send you a password reset link.";
  static const emailHint = "Email Address";
  static const resetPassword = "Send Reset Link";
  static const backToLogin = "Back to Login";

  //faq

  // Titles
  static const faqTitle  = 'FAQ';

  // Footer
  static const createdBy = 'Created by Ahmad Bhatti, Saad, Ishtiaq and Moeez';


  static const faqQ1 = 'Q1: How can I view my upload history and head count?';
  static const faqA1 =
      'Admins can access the admin dashboard to view user statistics, including head count and upload history.';

  static const faqQ2 = 'Q2: Why is my image flagged as a duplicate even though it\'s different?';
  static const faqA2 =
      'The system uses perceptual hashing to compare images. If the images have similar features (e.g., similar background, people, or objects), they may be flagged as near-duplicates. You can contact the admin to manually review and adjust the duplicate flag if necessary.';

  static const faqQ3 = 'Q3: How accurate is the head count detection?';
  static const faqA3 =
      'The YOLO model detects heads based on image objects. Accuracy can vary depending on the image quality, lighting, and crowding of the scene. Images with fewer distractions and better visibility will have higher detection accuracy.';

  static const faqQ4 = 'Q4: How can I prevent my images from being flagged as duplicates?';
  static const faqA4 =
      'To avoid duplicates, ensure your uploads are unique in terms of both content and timing. Avoid uploading similar images multiple times in a short period.';

  static const faqQ5 = 'Q5: How can I delete or correct an uploaded image?';
  static const faqA5 =
      'Only admins have the ability to delete or correct head count data for uploaded images. Contact an admin if you need to remove or update an image.';

  static const faqQ6 = 'Q6: Can I upload multiple images at once?';
  static const faqA6 =
      'Yes, you can upload multiple images at once, but the system will process each image individually for duplicates and head count classification.';


}
