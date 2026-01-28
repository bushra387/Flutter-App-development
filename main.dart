import 'package:flutter/material.dart';
import 'dart:math'; // Import for Random class
import 'package:url_launcher/url_launcher.dart'; // Import for launching URLs
import 'dart:convert'; // For base64 encoding/decoding and JSON
import 'package:http/http.dart' as http; // For making HTTP requests
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:typed_data';

// --- In-Memory Data Storage (NOT PERSISTENT) ---
// This data will be lost every time the app restarts.
// For a real app, you would use a backend database (e.g., Firebase, your own API).
Map<String, Map<String, dynamic>> _userProfiles = {};
String?
_loggedInUserEmail; // Stores the email of the currently "logged-in" user

// The main entry point for the Flutter application.
void main() async {
  WidgetsFlutterBinding.ensureInitialized(); // Ensure Flutter binding is initialized

  runApp(const FashionApp());
}

// The root widget of the application.
class FashionApp extends StatelessWidget {
  const FashionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fashion & Style',
      debugShowCheckedModeBanner: false, // Hides the debug banner
      theme: ThemeData(
        primarySwatch: Colors.blue, // Default blue theme
        visualDensity: VisualDensity
            .adaptivePlatformDensity, // Fixed typo: Visualasia to VisualDensity
        fontFamily:
            'Inter', // Using Inter font, assuming it's imported or default
      ),
      home: const SplashScreen(), // Set SplashScreen as the initial home screen
    );
  }
}

// SplashScreen widget for the animated app start.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(
        seconds: 2,
      ), // Animation duration for the text fade
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn, // Smooth ease-in animation
    );

    _controller.forward(); // Start the animation

    // Navigate to AuthScreen after the animation and a short delay
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (!mounted) return;
        Future.delayed(const Duration(milliseconds: 500), () {
          if (!mounted) return;
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const AuthScreen()),
          );
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose(); // Dispose the controller to prevent memory leaks
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Use a Stack to layer the background image and content
      body: Stack(
        children: [
          // Background image (black with text)
          Positioned.fill(
            child: Image.asset(
              // Changed to Image.asset
              'assets/images/splash_background.png', // Placeholder asset for splash screen background
              fit: BoxFit.cover, // Cover the entire screen
              errorBuilder: (context, error, stackTrace) => Container(
                color: Colors.black, // Fallback to solid black if image fails
                child: const Center(
                  child: Text(
                    'DesiGnFasHionStyLe',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ),
          // Centered content (animation and text)
          Center(
            child: FadeTransition(
              opacity: _animation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // The text with a colorful gradient effect
                  ShaderMask(
                    shaderCallback: (bounds) {
                      return const LinearGradient(
                        colors: [
                          Colors.red,
                          Colors.orange,
                          Colors.yellow,
                          Colors.green,
                          Colors.blue,
                          Colors.indigo,
                          Colors.purple,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ).createShader(bounds);
                    },
                    child: const Text(
                      'DesiGnFasHionStyLe', // Displaying the text directly
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors
                            .white, // This color is masked by the gradient
                        letterSpacing: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// AuthScreen widget for sign up and login options.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  bool _isLogin = true;
  bool _isDesigner = false; // Changed from _selectedRole to _isDesigner

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _authenticateUser() {
    // --- Development Auto-Login ---
    // If it's a login attempt and no user is currently logged in, auto-login as dev user.
    if (_isLogin && _loggedInUserEmail == null) {
      const String devEmail = "dev@example.com";
      // Ensure a dummy profile exists for dev user if not already
      if (!_userProfiles.containsKey(devEmail)) {
        _userProfiles[devEmail] = {
          'fullName': 'Dev User',
          'email': devEmail,
          'password': 'password', // Dummy password for dev
          'role': 'Designer', // Set role to Designer for dev account
        };
      }
      _loggedInUserEmail = devEmail;
      debugPrint('Auto-logged in as: $devEmail for development.');
      if (!context.mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const FashionHomePage()),
      );
      return; // Exit function after auto-login
    }
    // --- End Development Auto-Login ---

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();
    final String fullName = _nameController.text.trim();

    if (_isLogin) {
      // Simulate login
      if (_userProfiles.containsKey(email) &&
          _userProfiles[email]!['password'] == password) {
        _loggedInUserEmail = email; // Set logged-in user
        debugPrint('User logged in successfully: $email');
        if (!context.mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const FashionHomePage()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid email or password.')),
        );
        debugPrint('Login failed for: $email');
      }
    } else {
      // Simulate sign up
      if (_userProfiles.containsKey(email)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account with this email already exists.'),
          ),
        );
        debugPrint('Sign up failed: Email already exists: $email');
      } else {
        _userProfiles[email] = {
          'fullName': fullName,
          'email': email,
          'password': password, // In a real app, never store plain passwords!
          'role': _isDesigner
              ? 'Designer'
              : 'Explorer', // Updated role assignment
        };
        _loggedInUserEmail = email; // Log in the new user immediately
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created successfully!')),
        );
        debugPrint(
          'User signed up successfully: $email with role: ${_isDesigner ? 'Designer' : 'Explorer'}',
        );
        if (!context.mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const FashionHomePage()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        // Use Stack to layer elements
        children: [
          // Base black background
          Positioned.fill(child: Container(color: Colors.black)),
          // Home.png image with subtle opacity
          Positioned.fill(
            child: Image.asset(
              'assets/images/Home.png',
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation<double>(
                0.3,
              ), // Adjust opacity as needed
              errorBuilder: (context, error, stackTrace) => Container(
                color: Colors.black, // Fallback to solid black if image fails
                child: const Center(
                  child: Text(
                    'Background Image Failed to Load',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              ),
            ),
          ),
          // Existing login/signup form content
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _isLogin ? 'Welcome Back!' : 'Join Fashion & Style',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 40),
                    if (!_isLogin) ...[
                      TextFormField(
                        controller: _nameController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Full Name',
                          labelStyle: const TextStyle(color: Colors.white70),
                          hintText: 'Enter your full name',
                          hintStyle: const TextStyle(color: Colors.white54),
                          filled: true,
                          fillColor: const Color.fromARGB(
                            26,
                            255,
                            255,
                            255,
                          ), // Fixed: (255 * 0.1).round() = 26
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                          prefixIcon: const Icon(
                            Icons.person,
                            color: Colors.white70,
                          ),
                        ),
                        validator: (value) {
                          if (!_isLogin && (value == null || value.isEmpty)) {
                            return 'Please enter your name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      // Role selection for Sign Up - Changed to Yes/No buttons
                      const Text(
                        'Are you a designer?',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ChoiceChip(
                            label: const Text('Yes'),
                            selected: _isDesigner,
                            onSelected: (selected) {
                              setState(() {
                                _isDesigner = selected;
                              });
                            },
                            selectedColor: Theme.of(context).primaryColor,
                            labelStyle: TextStyle(
                              color: _isDesigner
                                  ? Colors.white
                                  : Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                            backgroundColor: const Color.fromARGB(
                              51,
                              255,
                              255,
                              255,
                            ), // Fixed: (255 * 0.2).round() = 51
                          ),
                          const SizedBox(width: 20),
                          ChoiceChip(
                            label: const Text('No'),
                            selected: !_isDesigner,
                            onSelected: (selected) {
                              setState(() {
                                _isDesigner = !selected;
                              });
                            },
                            selectedColor: Theme.of(context).primaryColor,
                            labelStyle: TextStyle(
                              color: !_isDesigner
                                  ? Colors.white
                                  : Colors.black87,
                              fontWeight: FontWeight.bold,
                            ),
                            backgroundColor: const Color.fromARGB(
                              51,
                              255,
                              255,
                              255,
                            ), // Fixed: (255 * 0.2).round() = 51
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Email',
                        labelStyle: const TextStyle(color: Colors.white70),
                        hintText: 'Enter your email',
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: const Color.fromARGB(
                          26,
                          255,
                          255,
                          255,
                        ), // Fixed: (255 * 0.1).round() = 26
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                        prefixIcon: const Icon(
                          Icons.email,
                          color: Colors.white70,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your email';
                        }
                        if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        labelStyle: const TextStyle(color: Colors.white70),
                        hintText: 'Enter your password',
                        hintStyle: const TextStyle(color: Colors.white54),
                        filled: true,
                        fillColor: const Color.fromARGB(
                          26,
                          255,
                          255,
                          255,
                        ), // Fixed: (255 * 0.1).round() = 26
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                        prefixIcon: const Icon(
                          Icons.lock,
                          color: Colors.white70,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your password';
                        }
                        if (value.length < 6) {
                          return 'Password must be at least 6 characters long';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          debugPrint('Forgot Password?');
                          // Implement forgot password functionality
                        },
                        child: Text(
                          'Forgot Password?',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _authenticateUser,
                        style:
                            ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              // Add a subtle gradient to the button
                              backgroundColor: Colors
                                  .transparent, // Make background transparent to show gradient
                              shadowColor: Colors.blueAccent.withAlpha(
                                128,
                              ), // Fixed: (255 * 0.5).round() = 128
                              elevation: 10, // Increased elevation
                            ).copyWith(
                              overlayColor: WidgetStateProperty.all(
                                // Changed from MaterialStateProperty
                                Colors.blueAccent.withAlpha(51),
                              ), // Fixed: (255 * 0.2).round() = 51
                              shape: WidgetStateProperty.all(
                                // Changed from MaterialStateProperty
                                RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: Colors.blueAccent.shade100,
                                    width: 1,
                                  ), // Light border
                                ),
                              ),
                            ),
                        child: Ink(
                          // Use Ink for gradient effect
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Colors.blueAccent,
                                Colors.lightBlueAccent,
                              ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Text(
                              _isLogin ? 'Login' : 'Sign Up',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isLogin
                              ? "Don't have an account?"
                              : "Already have an account?",
                          style: const TextStyle(color: Colors.white70),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isLogin =
                                  !_isLogin; // Toggle between login and sign up
                              _formKey.currentState
                                  ?.reset(); // Clear form fields on toggle
                              _emailController.clear();
                              _passwordController.clear();
                              _nameController.clear();
                              _isDesigner =
                                  false; // Reset designer status on toggle
                            });
                          },
                          child: Text(
                            _isLogin ? 'Sign Up' : 'Login',
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// The home page of the fashion app.
class FashionHomePage extends StatefulWidget {
  const FashionHomePage({super.key});

  @override
  State<FashionHomePage> createState() => _FashionHomePageState();
}

class _FashionHomePageState extends State<FashionHomePage> {
  int _selectedIndex =
      0; // State for the selected tab in the bottom navigation bar

  // List of widgets for each tab in the bottom navigation bar.
  // Added ShopScreen, BrandScreen, CommunityScreen
  late final List<Widget>
  _widgetOptions; // Made late to initialize with context

  @override
  void initState() {
    super.initState();
    _widgetOptions = <Widget>[
      const HomeScreen(),
      const ShopScreen(),
      const BrandScreen(),
      const CategoriesScreen(),
      const TrendsScreen(),
      const CommunityScreen(),
      ProfileScreen(
        loggedInUserEmail: _loggedInUserEmail,
      ), // Pass email to ProfileScreen
    ];
  }

  // Function to handle item taps on the bottom navigation bar.
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // Changed app name on the left side
        title: const Text(
          'DesiGnFasHionStyLe',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white, // White text for app bar title
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 23, 53, 104), // Blue app bar
        actions: [
          // Profile icon on the top right
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              // Navigate to the ProfileScreen when the icon is pressed
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) =>
                      ProfileScreen(loggedInUserEmail: _loggedInUserEmail),
                ),
              );
            },
            tooltip: 'View Profile', // Tooltip for accessibility
          ),
        ],
      ),
      body: Center(
        // Reverted body back to Center
        child: _widgetOptions.elementAt(
          _selectedIndex,
        ), // Displays the selected screen
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_bag),
            label: 'Shop',
          ), // New item
          BottomNavigationBarItem(
            icon: Icon(Icons.business),
            label: 'Brands',
          ), // New item
          BottomNavigationBarItem(
            icon: Icon(Icons.category),
            label: 'Categories',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.trending_up),
            label: 'Trends',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Community',
          ), // New item
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
        currentIndex: _selectedIndex, // Current selected index
        selectedItemColor: Colors.blueAccent, // Blue accent for selected items
        unselectedItemColor: Colors.grey, // Grey for unselected items
        onTap: _onItemTapped, // Callback when an item is tapped
        type: BottomNavigationBarType.fixed, // Ensures all items are visible
      ),
    );
  }
}

// --- Data Model for a Brand ---
// A more comprehensive model to include country, type, and social media links.
class Brand {
  final String name;
  final String country;
  final String type; // e.g., 'Popular', 'Small', 'Large'
  final String? websiteUrl;
  final String? instagramUrl;
  final String? facebookUrl;

  Brand({
    required this.name,
    required this.country,
    required this.type,
    this.websiteUrl,
    this.instagramUrl,
    this.facebookUrl,
  });
}

// --- Master list of all brands with their details ---
// This constant list cleanly separates brand data from the UI code.
final List<Brand> _allBrands = [
  // ==================== Pakistani Brands (20 brands) ====================
  // Popular
  Brand(
    name: 'Khaadi',
    country: 'Pakistan',
    type: 'Popular',
    websiteUrl: 'https://pk.khaadi.com/',
    instagramUrl: 'https://www.instagram.com/khaadiofficial/',
    facebookUrl: 'https://www.facebook.com/khaadi/',
  ),
  Brand(
    name: 'Sapphire',
    country: 'Pakistan',
    type: 'Popular',
    websiteUrl: 'https://pk.sapphireonline.pk/',
    instagramUrl: 'https://www.instagram.com/sapphirepakistan/',
    facebookUrl: 'https://www.facebook.com/sapphireofficial',
  ),
  Brand(
    name: 'Limelight',
    country: 'Pakistan',
    type: 'Popular',
    websiteUrl: 'https://www.limelight.pk/',
    instagramUrl: 'https://www.instagram.com/limelight.pret/',
    facebookUrl: 'https://www.facebook.com/Limelight.Official',
  ),
  Brand(
    name: 'Generation',
    country: 'Pakistan',
    type: 'Popular',
    websiteUrl: 'https://www.generation.com.pk/',
    instagramUrl: 'https://www.instagram.com/generation_pk/',
    facebookUrl: 'https://www.facebook.com/GENERATIONOfficial',
  ),
  Brand(
    name: 'Junaid Jamshed (J.)',
    country: 'Pakistan',
    type: 'Popular',
    websiteUrl: 'https://www.junaidjamshed.com/',
    instagramUrl: 'https://www.instagram.com/j.junaidjamshed/',
    facebookUrl: 'https://www.facebook.com/JunaidJamshedOfficial',
  ),
  Brand(
    name: 'Alkaram Studio',
    country: 'Pakistan',
    type: 'Popular',
    websiteUrl: 'https://www.alkaramstudio.com/',
    instagramUrl: 'https://www.instagram.com/alkaramstudio/',
    facebookUrl: 'https://www.facebook.com/alkaramstudio/',
  ),
  Brand(
    name: 'Bonanza Satrangi',
    country: 'Pakistan',
    type: 'Popular',
    websiteUrl: 'https://www.bonanzasatrangi.com/pk/',
    instagramUrl: 'https://www.instagram.com/bonanzasatrangi/',
    facebookUrl: 'https://www.facebook.com/BonanzaSatrangi/',
  ),
  Brand(
    name: 'Nishat Linen',
    country: 'Pakistan',
    type: 'Popular',
    websiteUrl: 'https://nishatlinen.com/',
    instagramUrl: 'https://www.instagram.com/nishatlinen/',
    facebookUrl: 'https://www.facebook.com/NishatLinenOfficial/',
  ),

  // Small
  Brand(
    name: 'Maria B.',
    country: 'Pakistan',
    type: 'Small',
    websiteUrl: 'https://www.mariab.pk/',
    instagramUrl: 'https://www.instagram.com/mariabofficial/',
    facebookUrl: 'https://www.facebook.com/mariabdesignofficial/',
  ),
  Brand(
    name: 'Asim Jofa',
    country: 'Pakistan',
    type: 'Small',
    websiteUrl: 'https://asimjofa.com/',
    instagramUrl: 'https://www.instagram.com/asimjofa/',
    facebookUrl: 'https://www.facebook.com/asimjofaofficial/',
  ),
  Brand(
    name: 'Sana Safinaz',
    country: 'Pakistan',
    type: 'Small',
    websiteUrl: 'https://www.sanasafinaz.com/',
    instagramUrl: 'https://www.instagram.com/sanasafinazofficial/',
    facebookUrl: 'https://www.facebook.com/sanasafinazofficial',
  ),
  Brand(
    name: 'Gulabo',
    country: 'Pakistan',
    type: 'Small',
    websiteUrl: 'https://gulabobyshaheen.com/',
    instagramUrl: 'https://www.instagram.com/gulabobyshaheen/',
    facebookUrl: 'https://www.facebook.com/GulaboPK/',
  ),
  Brand(
    name: ' Outfitters',
    country: 'Pakistan',
    type: 'Small',
    websiteUrl: 'https://outfitters.com.pk/',
    instagramUrl: 'https://www.instagram.com/outfitters_pk/',
    facebookUrl: 'https://www.facebook.com/outfitterspk',
  ),
  Brand(
    name: 'Ego',
    country: 'Pakistan',
    type: 'Small',
    websiteUrl: 'https://www.wearego.com.pk/',
    instagramUrl: 'https://www.instagram.com/wearego.pk/',
    facebookUrl: 'https://www.facebook.com/wearego.pk',
  ),
  Brand(
    name: 'Kayseria',
    country: 'Pakistan',
    type: 'Small',
    websiteUrl: 'https://kayseria.com/',
    instagramUrl: 'https://www.instagram.com/kayseria.official/',
    facebookUrl: 'https://www.facebook.com/Kayseria.Official',
  ),

  // Large
  Brand(
    name: 'Gul Ahmed',
    country: 'Pakistan',
    type: 'Large',
    websiteUrl: 'https://www.gulahmedshop.com/',
    instagramUrl: 'https://www.instagram.com/gulahmedfashion/',
    facebookUrl: 'https://www.facebook.com/Gulahmed.Official',
  ),
  Brand(
    name: 'Bareeze',
    country: 'Pakistan',
    type: 'Large',
    websiteUrl: 'https://www.bareeze.com/',
    instagramUrl: 'https://www.instagram.com/bareeze.official/',
    facebookUrl: 'https://www.facebook.com/BareezeOfficial',
  ),
  Brand(
    name: 'ChenOne',
    country: 'Pakistan',
    type: 'Large',
    websiteUrl: 'https://chenone.com/',
    instagramUrl: 'https://www.instagram.com/chenoneofficial/',
    facebookUrl: 'https://www.facebook.com/ChenOne.Official/',
  ),
  Brand(
    name: 'HSY',
    country: 'Pakistan',
    type: 'Large',
    websiteUrl: 'https://www.hsy.com.pk/',
    instagramUrl: 'https://www.instagram.com/theworldofhsy/',
    facebookUrl: 'https://www.facebook.com/HSYOnline',
  ),
  Brand(
    name: 'Charizma',
    country: 'Pakistan',
    type: 'Large',
    websiteUrl: 'https://www.charizma.pk/',
    instagramUrl: 'https://www.instagram.com/charizmaofficial/',
    facebookUrl: 'https://www.facebook.com/Charizma.pk',
  ),

  // ==================== UK Brands (15 brands) ====================
  // Popular
  Brand(
    name: 'ASOS',
    country: 'UK',
    type: 'Popular',
    websiteUrl: 'https://www.asos.com/',
    instagramUrl: 'https://www.instagram.com/asos/',
    facebookUrl: 'https://www.facebook.com/ASOS',
  ),
  Brand(
    name: 'Topshop',
    country: 'UK',
    type: 'Popular',
    websiteUrl: 'https://www.topshop.com/',
    instagramUrl: 'https://www.instagram.com/topshop/',
    facebookUrl: 'https://www.facebook.com/topshop',
  ),
  Brand(
    name: 'Burberry',
    country: 'UK',
    type: 'Popular',
    websiteUrl: 'https://uk.burberry.com/',
    instagramUrl: 'https://www.instagram.com/burberry/',
    facebookUrl: 'https://www.facebook.com/Burberry',
  ),
  Brand(
    name: 'Marks & Spencer',
    country: 'UK',
    type: 'Popular',
    websiteUrl: 'https://www.marksandspencer.com/',
    instagramUrl: 'https://www.instagram.com/marksandspencer/',
    facebookUrl: 'https://www.facebook.com/MarksandSpencer',
  ),
  Brand(
    name: 'River Island',
    country: 'UK',
    type: 'Popular',
    websiteUrl: 'https://www.riverisland.com/',
    instagramUrl: 'https://www.instagram.com/riverisland/',
    facebookUrl: 'https://www.facebook.com/riverisland',
  ),

  // Small
  Brand(
    name: 'Boohoo',
    country: 'UK',
    type: 'Small',
    websiteUrl: 'https://www.boohoo.com/',
    instagramUrl: 'https://www.instagram.com/boohoo/',
    facebookUrl: 'https://www.facebook.com/boohoo',
  ),
  Brand(
    name: 'AllSaints',
    country: 'UK',
    type: 'Small',
    websiteUrl: 'https://www.allsaints.com/',
    instagramUrl: 'https://www.instagram.com/allsaints/',
    facebookUrl: 'https://www.facebook.com/AllSaints',
  ),
  Brand(
    name: 'PrettyLittleThing',
    country: 'UK',
    type: 'Small',
    websiteUrl: 'https://www.prettylittlething.com/',
    instagramUrl: 'https://www.instagram.com/prettylittlething/',
    facebookUrl: 'https://www.facebook.com/prettylittlething',
  ),
  Brand(
    name: 'Missguided',
    country: 'UK',
    type: 'Small',
    websiteUrl: 'https://www.missguided.co.uk/',
    instagramUrl: 'https://www.instagram.com/missguided/',
    facebookUrl: 'https://www.facebook.com/missguided',
  ),
  Brand(
    name: 'Reiss',
    country: 'UK',
    type: 'Small',
    websiteUrl: 'https://www.reiss.com/',
    instagramUrl: 'https://www.instagram.com/reiss/',
    facebookUrl: 'https://www.facebook.com/ReissOfficial',
  ),

  // Large
  Brand(
    name: 'Next',
    country: 'UK',
    type: 'Large',
    websiteUrl: 'https://www.next.co.uk/',
    instagramUrl: 'https://www.instagram.com/nextofficial/',
    facebookUrl: 'https://www.facebook.com/nextofficial',
  ),
  Brand(
    name: 'Ted Baker',
    country: 'UK',
    type: 'Large',
    websiteUrl: 'https://www.tedbaker.com/',
    instagramUrl: 'https://www.instagram.com/tedbaker/',
    facebookUrl: 'https://www.facebook.com/TedBaker',
  ),
  Brand(
    name: 'Primark',
    country: 'UK',
    type: 'Large',
    websiteUrl: 'https://www.primark.com/',
    instagramUrl: 'https://www.instagram.com/primark/',
    facebookUrl: 'https://www.facebook.com/Primark',
  ),
  Brand(
    name: 'Barbour',
    country: 'UK',
    type: 'Large',
    websiteUrl: 'https://www.barbour.com/',
    instagramUrl: 'https://www.instagram.com/barbour/',
    facebookUrl: 'https://www.facebook.com/Barbour',
  ),
  Brand(
    name: 'French Connection',
    country: 'UK',
    type: 'Large',
    websiteUrl: 'https://www.frenchconnection.com/',
    instagramUrl: 'https://www.instagram.com/fcfrenchconnection/',
    facebookUrl: 'https://www.facebook.com/FrenchConnection',
  ),

  // ==================== USA Brands (17 brands) ====================
  // Popular
  Brand(
    name: 'Nike',
    country: 'USA',
    type: 'Popular',
    websiteUrl: 'https://www.nike.com/',
    instagramUrl: 'https://www.instagram.com/nike/',
    facebookUrl: 'https://www.facebook.com/nike',
  ),
  Brand(
    name: 'Levi\'s',
    country: 'USA',
    type: 'Popular',
    websiteUrl: 'https://www.levi.com/',
    instagramUrl: 'https://www.instagram.com/levis/',
    facebookUrl: 'https://www.facebook.com/Levis',
  ),
  Brand(
    name: 'Ralph Lauren',
    country: 'USA',
    type: 'Popular',
    websiteUrl: 'https://www.ralphlauren.com/',
    instagramUrl: 'https://www.instagram.com/ralphlauren/',
    facebookUrl: 'https://www.facebook.com/RalphLauren',
  ),
  Brand(
    name: 'Gap',
    country: 'USA',
    type: 'Popular',
    websiteUrl: 'https://www.gap.com/',
    instagramUrl: 'https://www.instagram.com/gap/',
    facebookUrl: 'https://www.facebook.com/gap',
  ),
  Brand(
    name: 'Calvin Klein',
    country: 'USA',
    type: 'Popular',
    websiteUrl: 'https://www.calvinklein.us/',
    instagramUrl: 'https://www.instagram.com/calvinklein/',
    facebookUrl: 'https://www.facebook.com/calvinklein',
  ),
  Brand(
    name: 'Tommy Hilfiger',
    country: 'USA',
    type: 'Popular',
    websiteUrl: 'https://usa.tommy.com/',
    instagramUrl: 'https://www.instagram.com/tommyhilfiger/',
    facebookUrl: 'https://www.facebook.com/tommyhilfiger',
  ),

  // Small
  Brand(
    name: 'Shein',
    country: 'USA',
    type: 'Small',
    websiteUrl: 'https://us.shein.com/',
    instagramUrl: 'https://www.instagram.com/sheinofficial/',
    facebookUrl: 'https://www.facebook.com/sheincom',
  ),
  Brand(
    name: 'Coach',
    country: 'USA',
    type: 'Small',
    websiteUrl: 'https://www.coach.com/',
    instagramUrl: 'https://www.instagram.com/coach/',
    facebookUrl: 'https://www.facebook.com/coach',
  ),
  Brand(
    name: 'Forever 21',
    country: 'USA',
    type: 'Small',
    websiteUrl: 'https://www.forever21.com/',
    instagramUrl: 'https://www.instagram.com/forever21/',
    facebookUrl: 'https://www.facebook.com/Forever21',
  ),
  Brand(
    name: 'Urban Outfitters',
    country: 'USA',
    type: 'Small',
    websiteUrl: 'https://www.urbanoutfitters.com/',
    instagramUrl: 'https://www.instagram.com/urbanoutfitters/',
    facebookUrl: 'https://www.facebook.com/urbanoutfitters',
  ),
  Brand(
    name: 'American Eagle',
    country: 'USA',
    type: 'Small',
    websiteUrl: 'https://www.ae.com/',
    instagramUrl: 'https://www.instagram.com/americaneagle/',
    facebookUrl: 'https://www.facebook.com/americaneagle',
  ),
  Brand(
    name: 'Madewell',
    country: 'USA',
    type: 'Small',
    websiteUrl: 'https://www.madewell.com/',
    instagramUrl: 'https://www.instagram.com/madewell/',
    facebookUrl: 'https://www.facebook.com/Madewell',
  ),

  // Large
  Brand(
    name: 'Amazon Fashion',
    country: 'USA',
    type: 'Large',
    websiteUrl: 'https://www.amazon.com/fashion/',
    instagramUrl: 'https://www.instagram.com/amazonfashion/',
    facebookUrl: 'https://www.facebook.com/amazonfashion',
  ),
  Brand(
    name: 'Michael Kors',
    country: 'USA',
    type: 'Large',
    websiteUrl: 'https://www.michaelkors.com/',
    instagramUrl: 'https://www.instagram.com/michaelkors/',
    facebookUrl: 'https://www.facebook.com/michaelkors',
  ),
  Brand(
    name: 'Guess',
    country: 'USA',
    type: 'Large',
    websiteUrl: 'https://www.guess.com/',
    instagramUrl: 'https://www.instagram.com/guess/',
    facebookUrl: 'https://www.facebook.com/GUESS',
  ),
  Brand(
    name: 'Kate Spade',
    country: 'USA',
    type: 'Large',
    websiteUrl: 'https://www.katespade.com/',
    instagramUrl: 'https://www.instagram.com/katespadeny/',
    facebookUrl: 'https://www.facebook.com/katespade',
  ),
  Brand(
    name: 'Marc Jacobs',
    country: 'USA',
    type: 'Large',
    websiteUrl: 'https://www.marcjacobs.com/',
    instagramUrl: 'https://www.instagram.com/marcjacobs/',
    facebookUrl: 'https://www.facebook.com/marcjacobs',
  ),

  // ==================== Italy Brands (15 brands) ====================
  // Popular
  Brand(
    name: 'Gucci',
    country: 'Italy',
    type: 'Popular',
    websiteUrl: 'https://www.gucci.com/it/en/',
    instagramUrl: 'https://www.instagram.com/gucci/',
    facebookUrl: 'https://www.facebook.com/Gucci',
  ),
  Brand(
    name: 'Prada',
    country: 'Italy',
    type: 'Popular',
    websiteUrl: 'https://www.prada.com/it/en.html',
    instagramUrl: 'https://www.instagram.com/prada/',
    facebookUrl: 'https://www.facebook.com/Prada',
  ),
  Brand(
    name: 'Versace',
    country: 'Italy',
    type: 'Popular',
    websiteUrl: 'https://www.versace.com/',
    instagramUrl: 'https://www.instagram.com/versace/',
    facebookUrl: 'https://www.facebook.com/Versace',
  ),
  Brand(
    name: 'Armani',
    country: 'Italy',
    type: 'Popular',
    websiteUrl: 'https://www.armani.com/',
    instagramUrl: 'https://www.instagram.com/armani/',
    facebookUrl: 'https://www.facebook.com/armani',
  ),
  Brand(
    name: 'Dolce & Gabbana',
    country: 'Italy',
    type: 'Popular',
    websiteUrl: 'https://www.dolcegabbana.com/',
    instagramUrl: 'https://www.instagram.com/dolcegabbana/',
    facebookUrl: 'https://www.facebook.com/DolceGabbana',
  ),

  // Small
  Brand(
    name: 'Miu Miu',
    country: 'Italy',
    type: 'Small',
    websiteUrl: 'https://www.miumiu.com/',
    instagramUrl: 'https://www.instagram.com/miumiu/',
    facebookUrl: 'https://www.facebook.com/MiuMiu',
  ),
  Brand(
    name: 'Max Mara',
    country: 'Italy',
    type: 'Small',
    websiteUrl: 'https://world.maxmara.com/',
    instagramUrl: 'https://www.instagram.com/maxmara/',
    facebookUrl: 'https://www.facebook.com/MaxMara',
  ),
  Brand(
    name: 'Missoni',
    country: 'Italy',
    type: 'Small',
    websiteUrl: 'https://www.missoni.com/',
    instagramUrl: 'https://www.instagram.com/missoni/',
    facebookUrl: 'https://www.facebook.com/missoni',
  ),
  Brand(
    name: 'Valentino',
    country: 'Italy',
    type: 'Small',
    websiteUrl: 'https://www.valentino.com/',
    instagramUrl: 'https://www.instagram.com/maisonvalentino/',
    facebookUrl: 'https://www.facebook.com/valentino',
  ),
  Brand(
    name: 'Moschino',
    country: 'Italy',
    type: 'Small',
    websiteUrl: 'https://www.moschino.com/',
    instagramUrl: 'https://www.instagram.com/moschino/',
    facebookUrl: 'https://www.facebook.com/MoschinoOfficial',
  ),

  // Large
  Brand(
    name: 'Fendi',
    country: 'Italy',
    type: 'Large',
    websiteUrl: 'https://www.fendi.com/it-en/',
    instagramUrl: 'https://www.instagram.com/fendi/',
    facebookUrl: 'https://www.facebook.com/Fendi',
  ),
  Brand(
    name: 'Bottega Veneta',
    country: 'Italy',
    type: 'Large',
    websiteUrl: 'https://www.bottegaveneta.com/it-it/',
    instagramUrl: 'https://www.instagram.com/bottegaveneta/',
    facebookUrl: 'https://www.facebook.com/bottegaveneta',
  ),
  Brand(
    name: 'Etro',
    country: 'Italy',
    type: 'Large',
    websiteUrl: 'https://www.etro.com/it_en/',
    instagramUrl: 'https://www.instagram.com/etro/',
    facebookUrl: 'https://www.facebook.com/EtroOfficial',
  ),
  Brand(
    name: 'Moncler',
    country: 'Italy',
    type: 'Large',
    websiteUrl: 'https://www.moncler.com/en-it/',
    instagramUrl: 'https://www.instagram.com/moncler/',
    facebookUrl: 'https://www.facebook.com/Moncler',
  ),
  Brand(
    name: 'Diesel',
    country: 'Italy',
    type: 'Large',
    websiteUrl: 'https://www.diesel.com/',
    instagramUrl: 'https://www.instagram.com/diesel/',
    facebookUrl: 'https://www.facebook.com/Diesel',
  ),

  // ==================== France Brands (15 brands) ====================
  // Popular
  Brand(
    name: 'Chanel',
    country: 'France',
    type: 'Popular',
    websiteUrl: 'https://www.chanel.com/',
    instagramUrl: 'https://www.instagram.com/chanelofficial/',
    facebookUrl: 'https://www.facebook.com/chanel',
  ),
  Brand(
    name: 'Dior',
    country: 'France',
    type: 'Popular',
    websiteUrl: 'https://www.dior.com/',
    instagramUrl: 'https://www.instagram.com/dior/',
    facebookUrl: 'https://www.facebook.com/Dior',
  ),
  Brand(
    name: 'Louis Vuitton',
    country: 'France',
    type: 'Popular',
    websiteUrl: 'https://us.louisvuitton.com/',
    instagramUrl: 'https://www.instagram.com/louisvuitton/',
    facebookUrl: 'https://www.facebook.com/LouisVuitton',
  ),
  Brand(
    name: 'Hermès',
    country: 'France',
    type: 'Popular',
    websiteUrl: 'https://www.hermes.com/us/en/',
    instagramUrl: 'https://www.instagram.com/hermes/',
    facebookUrl: 'https://www.facebook.com/hermes',
  ),
  Brand(
    name: 'Givenchy',
    country: 'France',
    type: 'Popular',
    websiteUrl: 'https://www.givenchy.com/',
    instagramUrl: 'https://www.instagram.com/givenchy/',
    facebookUrl: 'https://www.facebook.com/givenchy',
  ),

  // Small
  Brand(
    name: 'A.P.C.',
    country: 'France',
    type: 'Small',
    websiteUrl: 'https://www.apc-us.com/',
    instagramUrl: 'https://www.instagram.com/apc_paris/',
    facebookUrl: 'https://www.facebook.com/apc.official',
  ),
  Brand(
    name: 'Maje',
    country: 'France',
    type: 'Small',
    websiteUrl: 'https://us.maje.com/',
    instagramUrl: 'https://www.instagram.com/majeofficiel/',
    facebookUrl: 'https://www.facebook.com/MajeOfficiel',
  ),
  Brand(
    name: 'Sandro',
    country: 'France',
    type: 'Small',
    websiteUrl: 'https://us.sandro-paris.com/',
    instagramUrl: 'https://www.instagram.com/sandroparis/',
    facebookUrl: 'https://www.facebook.com/sandro.paris',
  ),
  Brand(
    name: 'Claudie Pierlot',
    country: 'France',
    type: 'Small',
    websiteUrl: 'https://us.claudiepierlot.com/',
    instagramUrl: 'https://www.instagram.com/claudiepierlot/',
    facebookUrl: 'https://www.facebook.com/ClaudiePierlotOfficiel',
  ),
  Brand(
    name: 'Zadig & Voltaire',
    country: 'France',
    type: 'Small',
    websiteUrl: 'https://www.zadig-et-voltaire.com/eu/en/',
    instagramUrl: 'https://www.instagram.com/zadigetvoltaire/',
    facebookUrl: 'https://www.facebook.com/ZadigetVoltaire',
  ),

  // Large
  Brand(
    name: 'Saint Laurent',
    country: 'France',
    type: 'Large',
    websiteUrl: 'https://www.ysl.com/us/shop-online/',
    instagramUrl: 'https://www.instagram.com/ysl/',
    facebookUrl: 'https://www.facebook.com/ysl',
  ),
  Brand(
    name: 'Celine',
    country: 'France',
    type: 'Large',
    websiteUrl: 'https://www.celine.com/en-us/',
    instagramUrl: 'https://www.instagram.com/celine/',
    facebookUrl: 'https://www.facebook.com/celineofficial',
  ),
  Brand(
    name: 'Balenciaga',
    country: 'France',
    type: 'Large',
    websiteUrl: 'https://www.balenciaga.com/en-us/',
    instagramUrl: 'https://www.instagram.com/balenciaga/',
    facebookUrl: 'https://www.facebook.com/Balenciaga',
  ),
  Brand(
    name: 'Lacoste',
    country: 'France',
    type: 'Large',
    websiteUrl: 'https://www.lacoste.com/us/',
    instagramUrl: 'https://www.instagram.com/lacoste/',
    facebookUrl: 'https://www.facebook.com/Lacoste',
  ),
  Brand(
    name: 'Longchamp',
    country: 'France',
    type: 'Large',
    websiteUrl: 'https://us.longchamp.com/',
    instagramUrl: 'https://www.instagram.com/longchamp/',
    facebookUrl: 'https://www.facebook.com/longchamp',
  ),

  // ==================== Japan Brands (15 brands) ====================
  // Popular
  Brand(
    name: 'Uniqlo',
    country: 'Japan',
    type: 'Popular',
    websiteUrl: 'https://www.uniqlo.com/jp/en/',
    instagramUrl: 'https://www.instagram.com/uniqlo/',
    facebookUrl: 'https://www.facebook.com/uniqlo',
  ),
  Brand(
    name: 'Comme des Garçons',
    country: 'Japan',
    type: 'Popular',
    websiteUrl: 'https://www.comme-des-garcons.com/',
    instagramUrl: 'https://www.instagram.com/commedesgarcons/',
    facebookUrl: 'https://www.facebook.com/commedesgarcons',
  ),
  Brand(
    name: 'Issey Miyake',
    country: 'Japan',
    type: 'Popular',
    websiteUrl: 'https://www.isseymiyake.com/en',
    instagramUrl: 'https://www.instagram.com/isseymiyakeofficial/',
    facebookUrl: 'https://www.facebook.com/isseymiyakeofficial',
  ),
  Brand(
    name: 'Kenzo',
    country: 'Japan',
    type: 'Popular',
    websiteUrl: 'https://www.kenzo.com/us/en/',
    instagramUrl: 'https://www.instagram.com/kenzo/',
    facebookUrl: 'https://www.facebook.com/kenzo',
  ),
  Brand(
    name: 'A Bathing Ape (BAPE)',
    country: 'Japan',
    type: 'Popular',
    websiteUrl: 'https://bape.com/',
    instagramUrl: 'https://www.instagram.com/bape_japan/',
    facebookUrl: 'https://www.facebook.com/BAPE.OFFICIAL',
  ),

  // Small
  Brand(
    name: 'Sacai',
    country: 'Japan',
    type: 'Small',
    websiteUrl: 'https://store.sacai.jp/',
    instagramUrl: 'https://www.instagram.com/sacaiofficial/',
    facebookUrl: 'https://www.facebook.com/sacaiofficial',
  ),
  Brand(
    name: 'Ambush',
    country: 'Japan',
    type: 'Small',
    websiteUrl: 'https://www.ambushdesign.com/',
    instagramUrl: 'https://www.instagram.com/ambush_official/',
    facebookUrl: 'https://www.facebook.com/AMBUSHdesign',
  ),
  Brand(
    name: 'Undercover',
    country: 'Japan',
    type: 'Small',
    websiteUrl: 'https://store.undercoverism.com/',
    instagramUrl: 'https://www.instagram.com/undercover_lab/',
    facebookUrl: 'https://www.facebook.com/UndercoverOfficial',
  ),
  Brand(
    name: 'Yohji Yamamoto',
    country: 'Japan',
    type: 'Small',
    websiteUrl: 'https://www.yohjiyamamoto.co.jp/en/',
    instagramUrl: 'https://www.instagram.com/yohjiyamamotoofficial/',
    facebookUrl: 'https://www.facebook.com/yohjiyamamotoofficial',
  ),
  Brand(
    name: 'Facetasm',
    country: 'Japan',
    type: 'Small',
    websiteUrl: 'http://facetasm.jp/en/',
    instagramUrl: 'https://www.instagram.com/facetasmofficial/',
    facebookUrl: 'https://www.facebook.com/facetasm',
  ),

  // Large
  Brand(
    name: 'Muji',
    country: 'Japan',
    type: 'Large',
    websiteUrl: 'https://www.muji.com/jp/ja/',
    instagramUrl: 'https://www.instagram.com/muji_global/',
    facebookUrl: 'https://www.facebook.com/muji.global',
  ),
  Brand(
    name: 'Onitsuka Tiger',
    country: 'Japan',
    type: 'Large',
    websiteUrl: 'https://www.onitsukatiger.com/jp/ja-jp/',
    instagramUrl: 'https://www.instagram.com/onitsukatiger/',
    facebookUrl: 'https://www.facebook.com/onitsukatiger',
  ),
  Brand(
    name: 'Billionaire Boys Club',
    country: 'Japan',
    type: 'Large',
    websiteUrl: 'https://www.bbcicecream.com/',
    instagramUrl: 'https://www.instagram.com/bbcicecream_jp/',
    facebookUrl: 'https://www.facebook.com/BillionaireBoysClub',
  ),
  Brand(
    name: 'Sacai',
    country: 'Japan',
    type: 'Large',
    websiteUrl: 'https://store.sacai.jp/',
    instagramUrl: 'https://www.instagram.com/sacaiofficial/',
    facebookUrl: 'https://www.facebook.com/sacaiofficial',
  ),
  Brand(
    name: 'Visvim',
    country: 'Japan',
    type: 'Large',
    websiteUrl: 'https://www.visvim.tv/',
    instagramUrl: 'https://www.instagram.com/visvim_official/',
    facebookUrl: 'https://www.facebook.com/VisvimOfficial',
  ),

  // ==================== International Brands (7 brands) ====================
  // Popular
  Brand(
    name: 'Zara',
    country: 'International',
    type: 'Popular',
    websiteUrl: 'https://www.zara.com/',
    instagramUrl: 'https://www.instagram.com/zara/',
    facebookUrl: 'https://www.facebook.com/Zara',
  ),
  Brand(
    name: 'H&M',
    country: 'International',
    type: 'Popular',
    websiteUrl: 'https://www2.hm.com/',
    instagramUrl: 'https://www.instagram.com/hm/',
    facebookUrl: 'https://www.facebook.com/hm',
  ),

  // Small
  Brand(
    name: 'Romwe',
    country: 'International',
    type: 'Small',
    websiteUrl: 'https://us.romwe.com/',
    instagramUrl: 'https://www.instagram.com/romwe/',
    facebookUrl: 'https://www.facebook.com/Romwe.Official/',
  ),
  Brand(
    name: 'BoohooMan',
    country: 'International',
    type: 'Small',
    websiteUrl: 'https://www.boohooman.com/',
    instagramUrl: 'https://www.instagram.com/boohoomanofficial/',
    facebookUrl: 'https://www.facebook.com/boohooman',
  ),

  // Large
  Brand(
    name: 'Amazon',
    country: 'International',
    type: 'Large',
    websiteUrl: 'https://www.amazon.com/',
    instagramUrl: 'https://www.instagram.com/amazon/',
    facebookUrl: 'https://www.facebook.com/amazon',
  ),
  Brand(
    name: 'AliExpress',
    country: 'International',
    type: 'Large',
    websiteUrl: 'https://www.aliexpress.com/',
    instagramUrl: 'https://www.instagram.com/aliexpress/',
    facebookUrl: 'https://www.facebook.com/aliexpress',
  ),
  Brand(
    name: 'eBay',
    country: 'International',
    type: 'Large',
    websiteUrl: 'https://www.ebay.com/',
    instagramUrl: 'https://www.instagram.com/ebay/',
    facebookUrl: 'https://www.facebook.com/eBay',
  ),
];

// --- BrandScreen widget for displaying filtered brands ---
class BrandScreen extends StatefulWidget {
  const BrandScreen({super.key});

  @override
  State<BrandScreen> createState() => _BrandScreenState();
}

class _BrandScreenState extends State<BrandScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _selectedCountry = 'Pakistan';
  String _selectedBrandType = 'Popular';

  List<Brand> _filteredBrands = [];
  final List<String> _countries = [
    'Pakistan',
    'UK',
    'USA',
    'Italy',
    'France',
    'Japan',
    'International',
  ];
  final List<String> _brandTypes = ['Popular', 'Small', 'Large'];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterBrands);
    _filterBrands(); // Initial filter to populate the list
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterBrands);
    _searchController.dispose();
    super.dispose();
  }

  // --- Helper function to launch URLs safely ---
  Future<void> _launchUrl(BuildContext context, String? urlString) async {
    if (urlString == null) return;
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open link. Please check the URL or your internet connection.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      debugPrint('Could not launch $urlString');
    }
  }

  // --- Filtering logic based on country, brand type, and search query ---
  void _filterBrands() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredBrands = _allBrands.where((brand) {
        final matchesCountry = brand.country == _selectedCountry;
        final matchesType = brand.type == _selectedBrandType;
        final matchesQuery = brand.name.toLowerCase().contains(query);
        return matchesCountry && matchesType && matchesQuery;
      }).toList();
    });
  }

  // --- Helper method to build a brand list tile ---
  Widget _buildBrandTile(BuildContext context, Brand brand) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: Colors.white.withAlpha(242), // 95% opacity
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blueAccent.withAlpha(50),
          child: Text(
            brand.name[0], // Display first letter of brand name
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.blueAccent,
            ),
          ),
        ),
        title: Text(
          brand.name,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.black87,
          ),
        ),
        // Action buttons for different links
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (brand.websiteUrl != null)
              IconButton(
                icon: const Icon(Icons.link, color: Colors.blue),
                onPressed: () => _launchUrl(context, brand.websiteUrl),
                tooltip: 'Website',
              ),
            if (brand.instagramUrl != null)
              IconButton(
                icon: const Icon(Icons.photo_camera, color: Colors.pink),
                onPressed: () => _launchUrl(context, brand.instagramUrl),
                tooltip: 'Instagram',
              ),
            if (brand.facebookUrl != null)
              IconButton(
                icon: const Icon(Icons.facebook, color: Colors.indigo),
                onPressed: () => _launchUrl(context, brand.facebookUrl),
                tooltip: 'Facebook',
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/page6.png'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Colors.black54, BlendMode.darken),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Brands'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // Country Selection Dropdown
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(50),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.white38),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: _selectedCountry,
                        dropdownColor: Colors.grey[800],
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: Colors.white70,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                        onChanged: (String? newValue) {
                          setState(() {
                            _selectedCountry = newValue!;
                            _filterBrands();
                          });
                        },
                        items: _countries.map<DropdownMenuItem<String>>((
                          String value,
                        ) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(value),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Brand Type Selection (Segmented Control style)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(50),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: _brandTypes
                          .map((type) => _buildTypeButton(type))
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Search Bar
                  TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search for a brand...',
                      hintStyle: const TextStyle(color: Colors.white70),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Colors.white70,
                      ),
                      filled: true,
                      fillColor: Colors.white.withAlpha(50),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide: const BorderSide(
                          color: Colors.blueAccent,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _filteredBrands.isEmpty
                  ? const Center(
                      child: Text(
                        'No brands found.',
                        style: TextStyle(fontSize: 18, color: Colors.white70),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _filteredBrands.length,
                      itemBuilder: (context, index) {
                        return _buildBrandTile(context, _filteredBrands[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method for the segmented control buttons
  Widget _buildTypeButton(String type) {
    final isSelected = _selectedBrandType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedBrandType = type;
            _filterBrands();
          });
        },
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.blueAccent : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Text(
            type,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white70,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }
}

// Placeholder screen for the Trends tab.
class TrendsScreen extends StatelessWidget {
  const TrendsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Trends Screen'));
  }
}

// Data model for a Product
class Product {
  final String id;
  final String name;
  final String category;
  final double price;
  final String imagePath;
  final String description;

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.imagePath,
    this.description = 'No description available.',
  });
}

// ShopScreen widget for displaying products.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Product> _filteredProducts = [];

  final List<Product> _allProducts = [
    Product(
      id: 'p1',
      name: 'Elegant Silk Dress',
      category: 'Women\'s Wear',
      price: 75.00,
      imagePath: 'assets/images/shop/dress1.jpg',
      description: 'A luxurious silk dress perfect for evening events.',
    ),
    Product(
      id: 'p2',
      name: 'Men\'s Casual Shirt',
      category: 'Men\'s Wear',
      price: 35.00,
      imagePath: 'assets/images/shop/shirt1.jpg',
      description: 'Comfortable cotton shirt for everyday wear.',
    ),
    Product(
      id: 'p3',
      name: 'Kids\' Dino T-Shirt',
      category: 'Kids\' Wear',
      price: 20.00,
      imagePath: 'assets/images/shop/kidstee1.jpg',
      description: 'Fun dinosaur print t-shirt for active kids.',
    ),
    Product(
      id: 'p4',
      name: 'Leather Handbag',
      category: 'Accessories',
      price: 120.00,
      imagePath: 'assets/images/shop/handbag1.jpg',
      description: 'Premium leather handbag with multiple compartments.',
    ),
    Product(
      id: 'p5',
      name: 'Formal Blazer',
      category: 'Men\'s Wear',
      price: 90.00,
      imagePath: 'assets/images/shop/blazer1.jpg',
      description: 'Sharp tailored blazer for a professional look.',
    ),
    Product(
      id: 'p6',
      name: 'Summer Floral Skirt',
      category: 'Women\'s Wear',
      price: 45.00,
      imagePath: 'assets/images/shop/skirt1.jpg',
      description: 'Lightweight floral skirt, ideal for summer days.',
    ),
    Product(
      id: 'p7',
      name: 'Sporty Sneakers',
      category: 'Footwear',
      price: 65.00,
      imagePath: 'assets/images/shop/shoes1.jpg',
      description: 'Comfortable and stylish sneakers for sports and casual.',
    ),
    Product(
      id: 'p8',
      name: 'Statement Necklace',
      category: 'Accessories',
      price: 30.00,
      imagePath: 'assets/images/shop/necklace1.jpg',
      description: 'Bold and elegant necklace to complete your outfit.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterProducts);
    _filterProducts(); // Initial filter to display all products
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterProducts);
    _searchController.dispose();
    super.dispose();
  }

  void _filterProducts() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredProducts = _allProducts.where((product) {
        return product.name.toLowerCase().contains(query) ||
            product.category.toLowerCase().contains(query) ||
            product.description.toLowerCase().contains(query);
      }).toList();
    });
  }

  void _addToCart(Product product) {
    debugPrint('Added ${product.name} to cart!');
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${product.name} added to cart!')));
    // In a real app, you would add this to a cart state management system
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[200],
              ),
            ),
          ),
          Expanded(
            child: _filteredProducts.isEmpty
                ? const Center(child: Text('No products found.'))
                : GridView.builder(
                    padding: const EdgeInsets.all(16.0),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16.0,
                          mainAxisSpacing: 16.0,
                          childAspectRatio:
                              0.7, // Adjust for product card height
                        ),
                    itemCount: _filteredProducts.length,
                    itemBuilder: (context, index) {
                      final product = _filteredProducts[index];
                      return Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Image.asset(
                                product.imagePath,
                                fit: BoxFit.cover,
                                width: double.infinity,
                                errorBuilder: (context, error, stackTrace) =>
                                    Container(
                                      color: Colors.grey[300],
                                      child: const Icon(
                                        Icons.broken_image,
                                        color: Colors.grey,
                                      ),
                                    ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                product.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                              ),
                              child: Text(
                                '\$${product.price.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: Colors.blueAccent,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: IconButton(
                                icon: const Icon(
                                  Icons.add_shopping_cart,
                                  color: Colors.green,
                                ),
                                onPressed: () => _addToCart(product),
                                tooltip: 'Add to Cart',
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// CategoryDetailScreen to show products for a specific category
class CategoryDetailScreen extends StatelessWidget {
  final String categoryName;
  final List<Product> products;

  const CategoryDetailScreen({
    super.key,
    required this.categoryName,
    required this.products,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(categoryName),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: products.isEmpty
          ? Center(child: Text('No products found for $categoryName.'))
          : GridView.builder(
              padding: const EdgeInsets.all(16.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 0.7,
              ),
              itemCount: products.length,
              itemBuilder: (context, index) {
                final product = products[index];
                return Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Image.asset(
                          product.imagePath,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: Colors.grey[300],
                                child: const Icon(
                                  Icons.broken_image,
                                  color: Colors.grey,
                                ),
                              ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          product.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: Text(
                          '\$${product.price.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: Colors.blueAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: IconButton(
                          icon: const Icon(
                            Icons.add_shopping_cart,
                            color: Colors.green,
                          ),
                          onPressed: () {
                            debugPrint('Added ${product.name} to cart!');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${product.name} added to cart!'),
                              ),
                            );
                          },
                          tooltip: 'Add to Cart',
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// CategoriesScreen widget for displaying main categories.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  // Sample products for categories (reusing from ShopScreen for simplicity)
  static final List<Product> _allProducts = [
    Product(
      id: 'p1',
      name: 'Elegant Silk Dress',
      category: 'Women\'s Wear',
      price: 75.00,
      imagePath: 'assets/images/shop/dress1.jpg',
      description: 'A luxurious silk dress perfect for evening events.',
    ),
    Product(
      id: 'p2',
      name: 'Men\'s Casual Shirt',
      category: 'Men\'s Wear',
      price: 35.00,
      imagePath: 'assets/images/shop/shirt1.jpg',
      description: 'Comfortable cotton shirt for everyday wear.',
    ),
    Product(
      id: 'p3',
      name: 'Kids\' Dino T-Shirt',
      category: 'Kids\' Wear',
      price: 20.00,
      imagePath: 'assets/images/shop/kidstee1.jpg',
      description: 'Fun dinosaur print t-shirt for active kids.',
    ),
    Product(
      id: 'p4',
      name: 'Leather Handbag',
      category: 'Accessories',
      price: 120.00,
      imagePath: 'assets/images/shop/handbag1.jpg',
      description: 'Premium leather handbag with multiple compartments.',
    ),
    Product(
      id: 'p5',
      name: 'Formal Blazer',
      category: 'Men\'s Wear',
      price: 90.00,
      imagePath: 'assets/images/shop/blazer1.jpg',
      description: 'Sharp tailored blazer for a professional look.',
    ),
    Product(
      id: 'p6',
      name: 'Summer Floral Skirt',
      category: 'Women\'s Wear',
      price: 45.00,
      imagePath: 'assets/images/shop/skirt1.jpg',
      description: 'Lightweight floral skirt, ideal for summer days.',
    ),
    Product(
      id: 'p7',
      name: 'Sporty Sneakers',
      category: 'Footwear',
      price: 65.00,
      imagePath: 'assets/images/shop/shoes1.jpg',
      description: 'Comfortable and stylish sneakers for sports and casual.',
    ),
    Product(
      id: 'p8',
      name: 'Statement Necklace',
      category: 'Accessories',
      price: 30.00,
      imagePath: 'assets/images/shop/necklace1.jpg',
      description: 'Bold and elegant necklace to complete your outfit.',
    ),
  ];

  List<Product> _getProductsByCategory(String category) {
    return _allProducts.where((p) => p.category == category).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              childAspectRatio: 1.0,
              children: [
                _buildCategoryCard(
                  context,
                  'Women\'s Wear',
                  Icons.girl,
                  _getProductsByCategory('Women\'s Wear'),
                ),
                _buildCategoryCard(
                  context,
                  'Men\'s Wear',
                  Icons.boy,
                  _getProductsByCategory('Men\'s Wear'),
                ),
                _buildCategoryCard(
                  context,
                  'Kids\' Wear',
                  Icons.child_care,
                  _getProductsByCategory('Kids\' Wear'),
                ),
                _buildCategoryCard(
                  context,
                  'Accessories',
                  Icons.watch,
                  _getProductsByCategory('Accessories'),
                ),
                _buildCategoryCard(
                  context,
                  'Footwear',
                  Icons.checkroom,
                  _getProductsByCategory('Footwear'),
                ), // Changed from Icons.shoe_print
                _buildCategoryCard(
                  context,
                  'Formal Wear',
                  Icons.work,
                  _getProductsByCategory('Formal Wear'),
                ),
                // Add more categories as needed
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryCard(
    BuildContext context,
    String title,
    IconData icon,
    List<Product> products,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                CategoryDetailScreen(categoryName: title, products: products),
          ),
        );
      },
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Colors.blueAccent),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// AIChatbotScreen (formerly AIStylistScreen) with Chatbot

class AIChatbotScreen extends StatefulWidget {
  const AIChatbotScreen({super.key});

  @override
  State<AIChatbotScreen> createState() => _AIChatbotScreenState();
}

class _AIChatbotScreenState extends State<AIChatbotScreen> {
  final TextEditingController _chatController = TextEditingController();
  final List<Map<String, dynamic>> _messages =
      []; // Changed to dynamic to hold text or image data
  bool _isLoading = false;

  Future<void> _generateImage(String userMessage) async {
    setState(() {
      _isLoading = true; // Show loading indicator
    });

    try {
      const String apiKey = ""; // Canvas will provide this key at runtime
      const String apiUrl =
          'https://generativelanguage.googleapis.com/v1beta/models/imagen-3.0-generate-002:predict?key=$apiKey';

      final payload = {
        "instances": {"prompt": userMessage},
        "parameters": {"sampleCount": 1},
      };

      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final base64Image = data['predictions'][0]['bytesBase64Encoded'];
        setState(() {
          _messages.add({'sender': 'ai', 'base64Image': base64Image});
        });
      } else {
        debugPrint('Image Generation API Error: ${response.statusCode}');
        debugPrint('Response Body: ${response.body}');
        setState(() {
          _messages.add({
            'sender': 'ai',
            'text':
                'Sorry, I could not generate an image at this moment. Please try again later.',
          });
        });
      }
    } catch (e) {
      debugPrint('Error calling image generation API: $e');
      setState(() {
        _messages.add({
          'sender': 'ai',
          'text':
              'An error occurred while connecting to the image generation service. Please check your internet connection.',
        });
      });
    } finally {
      setState(() {
        _isLoading = false; // Hide loading indicator
      });
    }
  }

  void _handleSendMessage() {
    final text = _chatController.text.trim();
    if (text.isNotEmpty) {
      setState(() {
        _messages.add({'sender': 'user', 'text': text});
      });
      _chatController.clear();
      _generateImage(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Stylist Image Generator'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isUser = message['sender'] == 'user';
                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5.0),
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.blueAccent : Colors.grey[300],
                      borderRadius: BorderRadius.circular(15.0),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 3,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    // Check if the message is an image or text
                    child: message.containsKey('base64Image')
                        ? Image.memory(
                            base64Decode(message['base64Image']),
                            fit: BoxFit.cover,
                          )
                        : Text(
                            message['text']!,
                            style: TextStyle(
                              color: isUser ? Colors.white : Colors.black87,
                            ),
                          ),
                  ),
                );
              },
            ),
          ),
          // Loading indicator
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(width: 10),
                    Text("Generating your design..."),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatController,
                    decoration: InputDecoration(
                      hintText: 'Describe your design idea...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25.0),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.grey[200],
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 10.0,
                      ),
                    ),
                    onSubmitted: (_) => _handleSendMessage(),
                  ),
                ),
                const SizedBox(width: 10.0),
                FloatingActionButton(
                  onPressed: _isLoading ? null : _handleSendMessage,
                  backgroundColor: _isLoading ? Colors.grey : Colors.blueAccent,
                  foregroundColor: Colors.white,
                  mini: true,
                  child: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// AIFaceShapeRecognizerScreen

// Main widget for the AI Face Shape Recognizer screen.

// This is the main widget that handles image picking and display

// --- Data Models ---

// Represents a single haircut recommendation
// Import permission_handler

// --- Data Models ---

// Represents a single haircut recommendation

class HaircutRecommendation {
  final String name;
  final String description;
  final String imageUrl; // Path to asset image
  final List<FaceShape> suitableFaceShapes;

  HaircutRecommendation({
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.suitableFaceShapes,
  });
}

// Enum to define different face shapes
enum FaceShape {
  oval,
  round,
  square,
  heart,
  long,
  diamond,
  triangle,
  unknown, // For initial state or if user doesn't select
}

// Extension to get a user-friendly name for the enum
extension FaceShapeExtension on FaceShape {
  String get displayName {
    switch (this) {
      case FaceShape.oval:
        return 'Oval';
      case FaceShape.round:
        return 'Round';
      case FaceShape.square:
        return 'Square';
      case FaceShape.heart:
        return 'Heart';
      case FaceShape.long:
        return 'Long';
      case FaceShape.diamond:
        return 'Diamond';
      case FaceShape.triangle:
        return 'Triangle';
      case FaceShape.unknown:
      default:
        return 'Select Your Face Shape';
    }
  }
}

// --- Main Application Widget ---

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Haircut Recommender',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        fontFamily: 'Inter', // Using Inter font as requested
      ),
      home: const FaceShapeRecommenderScreen(),
    );
  }
}

// --- FaceShapeRecommenderScreen ---

class FaceShapeRecommenderScreen extends StatefulWidget {
  const FaceShapeRecommenderScreen({super.key});

  @override
  State<FaceShapeRecommenderScreen> createState() =>
      _FaceShapeRecommenderScreenState();
}

class _FaceShapeRecommenderScreenState
    extends State<FaceShapeRecommenderScreen> {
  Uint8List? _userImageData; // Stores the user's picked image
  FaceShape _selectedFaceShape =
      FaceShape.unknown; // User's selected face shape
  final ImagePicker _picker = ImagePicker();

  // --- Placeholder Data for Haircut Recommendations ---
  // In a real app, this would likely come from a database or API.
  static final List<HaircutRecommendation> _allRecommendations = [
    HaircutRecommendation(
      name: 'Classic Bob',
      description:
          'A timeless and versatile cut that works well with many face shapes, especially oval and heart.',
      imageUrl: 'assets/images/classic_bob.jpg', // Placeholder image
      suitableFaceShapes: [FaceShape.oval, FaceShape.heart, FaceShape.square],
    ),
    HaircutRecommendation(
      name: 'Layered Waves',
      description:
          'Soft layers and waves add volume and can soften angular features, ideal for square and diamond faces.',
      imageUrl: 'assets/images/layered_waves.jpg', // Placeholder image
      suitableFaceShapes: [FaceShape.square, FaceShape.diamond, FaceShape.long],
    ),
    HaircutRecommendation(
      name: 'Pixie Cut',
      description:
          'Bold and chic, a pixie cut can highlight facial features and is great for oval and heart-shaped faces.',
      imageUrl: 'assets/images/pixie_cut.jpg', // Placeholder image
      suitableFaceShapes: [FaceShape.oval, FaceShape.heart],
    ),
    HaircutRecommendation(
      name: 'Long with Side Bangs',
      description:
          'Long hair with side-swept bangs can add width to a long face and soften a round face.',
      imageUrl: 'assets/images/long_side_bangs.jpg', // Placeholder image
      suitableFaceShapes: [FaceShape.long, FaceShape.round],
    ),
    HaircutRecommendation(
      name: 'Textured Crop',
      description:
          'A modern, short cut with texture, excellent for round and square face shapes to add definition.',
      imageUrl: 'assets/images/textured_crop.jpg', // Placeholder image
      suitableFaceShapes: [FaceShape.round, FaceShape.square],
    ),
    HaircutRecommendation(
      name: 'Fringe/Bangs',
      description:
          'Fringes can balance a long forehead and are great for long and oval face shapes.',
      imageUrl: 'assets/images/fringe.jpg', // Placeholder image
      suitableFaceShapes: [FaceShape.long, FaceShape.oval],
    ),
    HaircutRecommendation(
      name: 'Shag Haircut',
      description:
          'A versatile, layered cut with choppy ends, suitable for adding volume and movement to various face shapes.',
      imageUrl: 'assets/images/shag_haircut.jpg', // Placeholder image
      suitableFaceShapes: [
        FaceShape.oval,
        FaceShape.heart,
        FaceShape.long,
        FaceShape.round,
      ],
    ),
    HaircutRecommendation(
      name: 'Undercut',
      description:
          'A bold, modern style where the sides or back are shaved, creating contrast. Can work for many face shapes depending on the top length.',
      imageUrl: 'assets/images/undercut.jpg', // Placeholder image
      suitableFaceShapes: [
        FaceShape.square,
        FaceShape.round,
        FaceShape.oval,
        FaceShape.long,
      ],
    ),
  ];

  // --- Permission Handling and Image Picking ---

  Future<void> _requestPermissions() async {
    // Request camera permission
    var cameraStatus = await Permission.camera.status;
    if (!cameraStatus.isGranted) {
      cameraStatus = await Permission.camera.request();
      if (!cameraStatus.isGranted) {
        _showMessage('Camera permission denied. Cannot take photo.');
        return;
      }
    }

    // Request photos permission (for gallery)
    var photosStatus = await Permission.photos.status;
    if (!photosStatus.isGranted) {
      photosStatus = await Permission.photos.request();
      if (!photosStatus.isGranted) {
        _showMessage('Photos permission denied. Cannot pick from gallery.');
        return;
      }
    }
  }

  // Function to pick an image from the gallery
  Future<void> _pickImageFromGallery() async {
    await _requestPermissions(); // Request permissions before picking
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      await _displayUserImage(image);
    }
  }

  // Function to take a picture with the camera
  Future<void> _takePicture() async {
    await _requestPermissions(); // Request permissions before taking picture
    final XFile? image = await _picker.pickImage(source: ImageSource.camera);
    if (image != null) {
      await _displayUserImage(image);
    }
  }

  // Helper function to read the image and update the state
  Future<void> _displayUserImage(XFile image) async {
    final Uint8List bytes = await image.readAsBytes();
    setState(() {
      _userImageData = bytes;
    });
  }

  // Simple message box instead of alert()
  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // --- Build Methods ---

  @override
  Widget build(BuildContext context) {
    // Filter recommendations based on selected face shape
    final List<HaircutRecommendation> filteredRecommendations =
        _selectedFaceShape == FaceShape.unknown
        ? [] // Show nothing if no shape selected
        : _allRecommendations
              .where(
                (rec) => rec.suitableFaceShapes.contains(_selectedFaceShape),
              )
              .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Haircut Recommender'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section 1: User Image Capture/Display
            _buildSectionTitle('Your Photo (for reference)'),
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.blueAccent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      // Replaced withOpacity with Color.fromARGB
                      color: Color.fromARGB(
                        (255 * 0.1).round(),
                        0,
                        0,
                        0,
                      ), // 10% opacity
                      spreadRadius: 2,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: _userImageData != null
                      ? Image.memory(
                          _userImageData!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Center(
                                child: Text(
                                  'Failed to load image',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                        )
                      : const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.person,
                                size: 80,
                                color: Colors.blueGrey,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'Upload your photo',
                                style: TextStyle(
                                  color: Colors.blueGrey,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionButton(
                  icon: Icons.camera_alt,
                  label: 'Take Photo',
                  onPressed: _takePicture,
                ),
                const SizedBox(width: 15),
                _buildActionButton(
                  icon: Icons.photo_library,
                  label: 'Choose from Gallery',
                  onPressed: _pickImageFromGallery,
                ),
              ],
            ),
            const SizedBox(height: 30),

            // Section 2: Face Shape Selection
            _buildSectionTitle('Select Your Face Shape'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                // Replaced withOpacity with Color.fromARGB
                border: Border.all(
                  color: Color.fromARGB((255 * 0.5).round(), 63, 81, 181),
                ), // 50% opacity of blueAccent
                boxShadow: [
                  BoxShadow(
                    // Replaced withOpacity with Color.fromARGB
                    color: Color.fromARGB(
                      (255 * 0.05).round(),
                      0,
                      0,
                      0,
                    ), // 5% opacity
                    spreadRadius: 1,
                    blurRadius: 5,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<FaceShape>(
                  isExpanded: true,
                  value: _selectedFaceShape,
                  icon: const Icon(
                    Icons.arrow_drop_down,
                    color: Colors.blueAccent,
                  ),
                  style: const TextStyle(fontSize: 16, color: Colors.black87),
                  onChanged: (FaceShape? newValue) {
                    setState(() {
                      _selectedFaceShape = newValue!;
                    });
                  },
                  items: FaceShape.values.map((FaceShape shape) {
                    return DropdownMenuItem<FaceShape>(
                      value: shape,
                      child: Text(
                        shape.displayName,
                        style: TextStyle(
                          fontWeight: shape == FaceShape.unknown
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: shape == FaceShape.unknown
                              ? Colors.blueAccent
                              : Colors.black87,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 30),

            // Section 3: Haircut Recommendations
            _buildSectionTitle(
              'Recommended Haircuts for ${_selectedFaceShape.displayName} Face',
            ),
            const SizedBox(height: 10),
            if (filteredRecommendations.isEmpty &&
                _selectedFaceShape != FaceShape.unknown)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    'No specific recommendations found for ${_selectedFaceShape.displayName} face shape yet. Try another!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ),
              )
            else if (_selectedFaceShape == FaceShape.unknown)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    'Please select your face shape above to see recommendations.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2, // Two cards per row
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio: 0.7, // Adjust as needed for content
                ),
                itemCount: filteredRecommendations.length,
                itemBuilder: (context, index) {
                  final recommendation = filteredRecommendations[index];
                  return _buildRecommendationCard(recommendation);
                },
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Helper for section titles
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  // Helper for action buttons (Take Photo, Choose from Gallery)
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        elevation: 5,
        // Replaced withOpacity with Color.fromARGB
        shadowColor: Color.fromARGB(
          (255 * 0.3).round(),
          63,
          81,
          181,
        ), // 30% opacity of blueAccent
      ),
    );
  }

  // Helper to build a single recommendation card
  Widget _buildRecommendationCard(HaircutRecommendation rec) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 3,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(15),
              ),
              child: Image.asset(
                rec.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  color: Colors.grey[300],
                  child: const Center(
                    child: Icon(
                      Icons.broken_image,
                      size: 50,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rec.name,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    rec.description,
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Data model for a Salon
class Salon {
  final String name;
  final String address;
  final String url; // Website for online booking

  Salon({required this.name, required this.address, required this.url});
}

// SalonScreen widget
class SalonScreen extends StatefulWidget {
  const SalonScreen({super.key});

  @override
  State<SalonScreen> createState() => _SalonScreenState();
}

class _SalonScreenState extends State<SalonScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Salon> _filteredSalons = [];

  final List<Salon> _pakistaniSalons = [
    Salon(
      name: 'Depilex Beauty Clinic & Institute',
      address: 'Lahore, Karachi, Islamabad',
      url: 'https://depilex.com.pk/',
    ),
    Salon(
      name: 'Nabila\'s Salon',
      address: 'Karachi, Lahore',
      url: 'https://www.nabila.net/',
    ),
    Salon(
      name: 'Tariq Amin Salon',
      address: 'Islamabad, Lahore',
      url: 'https://www.tariqamin.com/',
    ),
    Salon(
      name: 'Toni&Guy (Pakistan)',
      address: 'Lahore, Karachi',
      url: 'https://toniandguy.pk/',
    ),
    Salon(
      name: 'Alle\'nora by Almas',
      address: 'Lahore',
      url: 'https://www.facebook.com/alllenorabyslmas/',
    ), // Example Facebook page
    Salon(
      name: 'Sabs The Salon',
      address: 'Karachi',
      url: 'https://www.sabsthesalon.com/',
    ),
    Salon(
      name: 'Peng\'s Salon',
      address: 'Lahore',
      url: 'https://www.facebook.com/PengsSalonOfficial/',
    ),
    Salon(
      name: 'Asma T Salon',
      address: 'Islamabad',
      url: 'https://www.instagram.com/asmatsalon/',
    ), // Example Instagram page
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterSalons);
    _filterSalons(); // Initial filter to display all salons
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterSalons);
    _searchController.dispose();
    super.dispose();
  }

  void _filterSalons() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredSalons = _pakistaniSalons.where((salon) {
        return salon.name.toLowerCase().contains(query) ||
            salon.address.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _launchUrl(BuildContext context, String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open link: $urlString. Please check the URL or your internet connection.',
          ),
          backgroundColor: Colors.redAccent,
        ),
      );
      debugPrint('Could not launch $urlString');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Salon Services'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search salons...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[200],
              ),
            ),
          ),
          Expanded(
            child: _filteredSalons.isEmpty
                ? const Center(child: Text('No salons found.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    itemCount: _filteredSalons.length,
                    itemBuilder: (context, index) {
                      final salon = _filteredSalons[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 8.0),
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: const Icon(
                            Icons.store,
                            color: Colors.blueAccent,
                          ),
                          title: Text(
                            salon.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            salon.address,
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.link, color: Colors.green),
                            onPressed: () => _launchUrl(context, salon.url),
                            tooltip: 'Visit Website for Booking',
                          ),
                          onTap: () => _launchUrl(
                            context,
                            salon.url,
                          ), // Tap tile to open link
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const Text(
                  'Looking for more? Explore our premium salon partners for exclusive deals!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () {
                    debugPrint('Explore Premium Salons tapped');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Exploring premium salon partners... (Feature Coming Soon!)',
                        ),
                      ),
                    );
                    // TODO: Implement navigation to a premium salons screen
                  },
                  icon: const Icon(Icons.star, color: Colors.white),
                  label: const Text('Explore Premium Salons'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Class to represent a design item (image or video)
class DesignItem {
  final String type; // 'image' or 'video'
  final String path; // Asset path for image or video
  final String? thumbnailPath; // Thumbnail for video (optional)

  DesignItem({required this.type, required this.path, this.thumbnailPath});
}

// Screen to display design categories
class DesignCategoryScreen extends StatelessWidget {
  final String title;
  final List<DesignItem> designItems;

  const DesignCategoryScreen({
    super.key,
    required this.title,
    required this.designItems,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: designItems.isEmpty
          ? const Center(
              child: Text(
                'No designs available yet.',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 0.75, // Adjust as needed
              ),
              itemCount: designItems.length,
              itemBuilder: (context, index) {
                final item = designItems[index];
                return Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              item.type == 'image'
                                  ? item.path
                                  : (item.thumbnailPath ??
                                        'assets/images/video_placeholder.png'), // Use video thumbnail or generic placeholder
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    color: Colors.grey[300],
                                    child: const Icon(
                                      Icons.broken_image,
                                      color: Colors.grey,
                                    ),
                                  ),
                            ),
                            if (item.type == 'video')
                              Center(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color.fromARGB(
                                      138,
                                      0,
                                      0,
                                      0,
                                    ), // Fixed: withOpacity
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.play_circle_fill,
                                      color: Colors.white,
                                      size: 40,
                                    ),
                                    onPressed: () {
                                      // TODO: Implement video playback logic here
                                      // You would typically use a package like 'video_player'
                                      debugPrint('Play video: ${item.path}');
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Playing video: ${item.path}',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          item.path
                              .split('/')
                              .last
                              .split('.')
                              .first, // Simple name from path
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// Class to represent a fashion style item
class FashionStyleItem {
  final String name;
  final String imagePath; // Changed from imageUrl to imagePath
  final String description; // A short description of the style

  FashionStyleItem({
    required this.name,
    required this.imagePath, // Changed from imageUrl to imagePath
    required this.description,
  });
}

// Screen to display fashion style categories
class FashionStyleCategoryScreen extends StatelessWidget {
  final String title;
  final List<FashionStyleItem> styleItems;

  const FashionStyleCategoryScreen({
    super.key,
    required this.title,
    required this.styleItems,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: styleItems.isEmpty
          ? const Center(
              child: Text(
                'No styles available yet for this category.',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: styleItems.length,
              itemBuilder: (context, index) {
                final item = styleItems[index];
                return Card(
                  elevation: 4,
                  margin: const EdgeInsets.only(bottom: 16.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.asset(
                        // Changed to Image.asset
                        item.imagePath, // Changed to imagePath
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          height: 200,
                          width: double.infinity,
                          color: Colors.grey[300],
                          child: const Icon(
                            Icons.broken_image,
                            color: Colors.grey,
                            size: 50,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.description,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.bottomRight,
                              child: ElevatedButton(
                                onPressed: () {
                                  debugPrint('View ${item.name} details');
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Viewing details for ${item.name}',
                                      ),
                                    ),
                                  );
                                  // TODO: Navigate to a detailed view for this style item
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blueAccent,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text('View More'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// Screen to display all design categories (Shirt, Trouser, Neck)
class AllDesignCategoriesScreen extends StatelessWidget {
  const AllDesignCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Design Categories'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2, // Two categories per row
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              childAspectRatio: 1.0, // Square cards
              children: [
                _buildCategoryCard(
                  context,
                  'Shirt Design',
                  Icons.checkroom, // Icon for shirt
                  HomeScreen.shirtDesigns, // Access static data from HomeScreen
                ),
                _buildCategoryCard(
                  context,
                  'Trouser Design',
                  Icons
                      .checkroom, // Changed from Icons.裤 to a valid Material Icon
                  HomeScreen
                      .trouserDesigns, // Access static data from HomeScreen
                ),
                _buildCategoryCard(
                  context,
                  'Shirt Neck Design',
                  Icons.cut, // Icon for cutting/design
                  HomeScreen
                      .shirtNeckDesigns, // Access static data from HomeScreen
                ),
                // Add more categories as needed
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to build a category card for designs (copied from HomeScreen)
  Widget _buildCategoryCard(
    BuildContext context,
    String title,
    IconData icon,
    List<DesignItem> items,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                DesignCategoryScreen(title: title, designItems: items),
          ),
        );
      },
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Colors.blueAccent),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Screen to display all fashion style categories (Casual, Formal, etc.)
class AllFashionStyleCategoriesScreen extends StatelessWidget {
  const AllFashionStyleCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Fashion Styles'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2, // Two categories per row
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              childAspectRatio: 1.0, // Square cards
              children: [
                HomeScreen._buildFashionStyleCategoryCard(
                  // Fixed: Access static method from HomeScreen
                  context,
                  'Casual',
                  Icons.emoji_people, // Icon for casual
                  HomeScreen.casualStyles, // Access static data from HomeScreen
                ),
                HomeScreen._buildFashionStyleCategoryCard(
                  // Fixed: Access static method from HomeScreen
                  context,
                  'Formal',
                  Icons.business_center, // Icon for formal
                  HomeScreen.formalStyles, // Access static data from HomeScreen
                ),
                HomeScreen._buildFashionStyleCategoryCard(
                  // Fixed: Access static method from HomeScreen
                  context,
                  'Bohemian',
                  Icons.flare, // Icon for bohemian/free-spirited
                  HomeScreen
                      .bohemianStyles, // Access static data from HomeScreen
                ),
                HomeScreen._buildFashionStyleCategoryCard(
                  // Fixed: Access static method from HomeScreen
                  context,
                  'Streetwear',
                  Icons.directions_run, // Icon for active/street
                  HomeScreen
                      .streetwearStyles, // Access static data from HomeScreen
                ),
                HomeScreen._buildFashionStyleCategoryCard(
                  // Fixed: Access static method from HomeScreen
                  context,
                  'Vintage',
                  Icons.timer, // Icon for vintage/old
                  HomeScreen
                      .vintageStyles, // Access static data from HomeScreen
                ),
                HomeScreen._buildFashionStyleCategoryCard(
                  // Fixed: Access static method from HomeScreen
                  context,
                  'Minimalist',
                  Icons.line_style, // Icon for minimalist/simple
                  HomeScreen
                      .minimalistStyles, // Access static data from HomeScreen
                ),
                // Add more categories as needed
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to build a category card for fashion styles (copied from HomeScreen)
  static Widget _buildFashionStyleCategoryCard(
    // Made static to be accessible from HomeScreen
    BuildContext context,
    String title,
    IconData icon,
    List<FashionStyleItem> items,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                FashionStyleCategoryScreen(title: title, styleItems: items),
          ),
        );
      },
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Colors.blueAccent),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Generic Style Tips Screen for the "Style" card
class StyleTipsScreen extends StatefulWidget {
  const StyleTipsScreen({super.key});

  @override
  State<StyleTipsScreen> createState() => _StyleTipsScreenState();
}

class _StyleTipsScreenState extends State<StyleTipsScreen> {
  final List<String> _styleTips = [
    "Tip 1: Invest in timeless basics like a classic white shirt and well-fitting jeans.",
    "Tip 2: Accessorize wisely – a statement necklace or a stylish watch can elevate any outfit.",
    "Tip 3: Understand your body shape to choose clothes that flatter your figure.",
    "Tip 4: Don't be afraid to experiment with colors and patterns, but balance them with neutrals.",
    "Tip 5: Comfort is key. If you don't feel good in it, you won't look good in it.",
    "Tip 6: Always consider the occasion and dress appropriately.",
    "Tip 7: A good tailor can make even inexpensive clothes look custom-made.",
    "Tip 8: Clean and well-maintained shoes can make a huge difference to your overall look.",
    "Tip 9: Build a capsule wardrobe with versatile pieces that can be mixed and matched.",
    "Tip 10: Confidence is your best accessory. Wear what makes you feel great!",
  ];

  String _currentTip = "Tap 'Get a New Tip' for daily style inspiration!";
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _getNewTip(); // Display a tip on initial load
  }

  void _getNewTip() {
    setState(() {
      _currentTip = _styleTips[_random.nextInt(_styleTips.length)];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Style Tips'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.lightbulb_outline,
                size: 80,
                color: Colors.amber,
              ),
              const SizedBox(height: 20),
              const Text(
                'Discover personalized style advice and tips here!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                margin: const EdgeInsets.symmetric(horizontal: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Text(
                        _currentTip,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 15),
                      ElevatedButton.icon(
                        onPressed: _getNewTip,
                        icon: const Icon(Icons.refresh, size: 20),
                        label: const Text('Get a New Tip'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const StyleQuizScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.quiz, size: 24),
                label: const Text('Take Style Quiz'),
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      Colors.green, // Different color for quiz button
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 15,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Coming soon: Advanced style recommendations based on your preferences and AI analysis.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Class to represent a quiz question
class QuizQuestion {
  final String question;
  final List<String> options;
  final Map<String, String> outcomeMapping; // Maps option to a style outcome

  QuizQuestion({
    required this.question,
    required this.options,
    required this.outcomeMapping,
  });
}

// New Style Quiz Screen
class StyleQuizScreen extends StatefulWidget {
  const StyleQuizScreen({super.key});

  @override
  State<StyleQuizScreen> createState() => _StyleQuizScreenState();
}

class _StyleQuizScreenState extends State<StyleQuizScreen> {
  final List<QuizQuestion> _questions = [
    QuizQuestion(
      question: "Which best describes your ideal everyday outfit?",
      options: [
        "Comfortable and relaxed (e.g., jeans, t-shirt, sneakers)",
        "Polished and structured (e.g., tailored trousers, blouse, loafers)",
        "Flowy and artistic (e.g., maxi dress, sandals, layered jewelry)",
        "Edgy and bold (e.g., graphic tee, ripped jeans, chunky boots)",
      ],
      outcomeMapping: {
        "Comfortable and relaxed (e.g., jeans, t-shirt, sneakers)": "Casual",
        "Polished and structured (e.g., tailored trousers, blouse, loafers)":
            "Formal",
        "Flowy and artistic (e.g., maxi dress, sandals, layered jewelry)":
            "Bohemian",
        "Edgy and bold (e.g., graphic tee, ripped jeans, chunky boots)":
            "Streetwear",
      },
    ),
    QuizQuestion(
      question: "What's your preferred color palette?",
      options: [
        "Neutrals (black, white, grey, beige)",
        "Vibrant and bold colors",
        "Earthy tones and muted shades",
        "Pastels and soft hues",
      ],
      outcomeMapping: {
        "Neutrals (black, white, grey, beige)": "Minimalist",
        "Vibrant and bold colors": "Streetwear",
        "Earthy tones and muted shades": "Bohemian",
        "Pastels and soft hues": "Classic", // New outcome
      },
    ),
    QuizQuestion(
      question: "How do you feel about accessories?",
      options: [
        "Minimalist - less is more",
        "Statement pieces - the bolder, the better",
        "Layered and eclectic",
        "Functional and practical",
      ],
      outcomeMapping: {
        "Minimalist - less is more": "Minimalist",
        "Statement pieces - the bolder, the better": "Streetwear",
        "Layered and eclectic": "Bohemian",
        "Functional and practical": "Casual",
      },
    ),
  ];

  int _currentQuestionIndex = 0;
  String? _selectedAnswer;
  final Map<String, int> _styleScores = {
    "Casual": 0,
    "Formal": 0,
    "Bohemian": 0,
    "Streetwear": 0,
    "Minimalist": 0,
    "Classic": 0,
  };
  String _quizResult = '';

  void _selectAnswer(String? answer) {
    setState(() {
      _selectedAnswer = answer;
    });
  }

  void _nextQuestion() {
    if (_selectedAnswer != null) {
      // Award points based on outcome mapping
      final currentQuestion = _questions[_currentQuestionIndex];
      final outcome = currentQuestion.outcomeMapping[_selectedAnswer];
      if (outcome != null) {
        _styleScores[outcome] = (_styleScores[outcome] ?? 0) + 1;
      }

      setState(() {
        _currentQuestionIndex++;
        _selectedAnswer = null; // Reset for next question
      });
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select an answer.')));
    }
  }

  void _showResult() {
    String dominantStyle = "Unique"; // Default if no clear dominant style
    int maxScore = 0;

    _styleScores.forEach((style, score) {
      if (score > maxScore) {
        maxScore = score;
        dominantStyle = style;
      } else if (score == maxScore && style != dominantStyle) {
        // If there's a tie, indicate a blend
        dominantStyle = "$dominantStyle & $style";
      }
    });

    setState(() {
      _quizResult = "Your dominant style is: $dominantStyle!";
      // You can add more detailed descriptions based on the dominant style
      switch (dominantStyle) {
        case "Casual":
          _quizResult += "\nYou love comfort and effortless looks.";
          break;
        case "Formal":
          _quizResult += "\nYou prefer sophisticated and structured attire.";
          break;
        case "Bohemian":
          _quizResult += "\nYou embrace a free-spirited, artistic aesthetic.";
          break;
        case "Streetwear":
          _quizResult += "\nYou enjoy bold, urban, and trendy fashion.";
          break;
        case "Minimalist":
          _quizResult +=
              "\nYou appreciate clean lines and understated elegance.";
          break;
        case "Classic":
          _quizResult += "\nYou gravitate towards timeless and elegant pieces.";
          break;
        default:
          _quizResult +=
              "\nExplore different styles to define your unique look!";
      }
    });
  }

  void _resetQuiz() {
    setState(() {
      _currentQuestionIndex = 0;
      _selectedAnswer = null;
      _styleScores.updateAll((key, value) => 0); // Reset all scores to 0
      _quizResult = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Style Quiz'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: _quizResult.isEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Question ${_currentQuestionIndex + 1}/${_questions.length}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _questions[_currentQuestionIndex].question,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ..._questions[_currentQuestionIndex].options.map((option) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: RadioListTile<String>(
                        title: Text(option),
                        value: option,
                        groupValue: _selectedAnswer,
                        onChanged: _selectAnswer,
                        activeColor: Colors.blueAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: _selectedAnswer == option
                                ? Colors.blueAccent
                                : Colors.grey[300]!,
                            width: _selectedAnswer == option ? 2 : 1,
                          ),
                        ),
                        tileColor: Colors.grey[50],
                      ),
                    );
                  }), // Fixed unnecessary .toList()
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _currentQuestionIndex < _questions.length - 1
                          ? _nextQuestion
                          : _showResult,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        _currentQuestionIndex < _questions.length - 1
                            ? 'Next Question'
                            : 'Finish Quiz',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            : Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.star, size: 80, color: Colors.amber),
                    const SizedBox(height: 20),
                    Text(
                      'Quiz Result:',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueAccent,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _quizResult,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: _resetQuiz,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Retake Quiz',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(
                          context,
                        ).pop(); // Go back to Style Tips Screen
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.blueAccent),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Back to Style Tips',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.blueAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

// Placeholder screen for the Home tab.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Sample design data (replace with your actual asset paths)
  static final List<DesignItem> shirtDesigns = [
    DesignItem(type: 'image', path: 'assets/images/designs/shirts/shirt1.jpg'),
    DesignItem(type: 'image', path: 'assets/images/designs/shirts/shirt2.jpg'),
    DesignItem(
      type: 'video',
      path: 'assets/videos/shirts/shirt_video1.mp4',
      thumbnailPath: 'assets/images/video_thumbnail_shirt1.jpg',
    ),
    // Add more shirt designs
  ];

  static final List<DesignItem> trouserDesigns = [
    DesignItem(
      type: 'image',
      path: 'assets/images/designs/trousers/trouser1.jpg',
    ),
    DesignItem(
      type: 'image',
      path: 'assets/images/designs/trousers/trouser2.jpg',
    ),
    // Add more trouser designs
  ];

  static final List<DesignItem> shirtNeckDesigns = [
    DesignItem(type: 'image', path: 'assets/images/designs/necks/neck1.jpg'),
    DesignItem(
      type: 'video',
      path: 'assets/videos/necks/neck_video1.mp4',
      thumbnailPath: 'assets/images/video_thumbnail_neck1.jpg',
    ),
    // Add more shirt neck designs
  ];

  // Sample fashion style data (replace with your actual image URLs and descriptions)
  static final List<FashionStyleItem> casualStyles = [
    FashionStyleItem(
      name: 'Comfortable Everyday',
      imagePath:
          'assets/images/fashion_styles/casual1.jpg', // Changed to asset path
      description: 'Relaxed and easy-going outfits for daily wear.',
    ),
    FashionStyleItem(
      name: 'Sporty Chic',
      imagePath:
          'assets/images/fashion_styles/casual2.jpg', // Changed to asset path
      description: 'Blending athletic wear with stylish elements.',
    ),
  ];

  static final List<FashionStyleItem> formalStyles = [
    FashionStyleItem(
      name: 'Classic Business Attire',
      imagePath:
          'assets/images/fashion_styles/formal1.jpg', // Changed to asset path
      description: 'Sharp and professional looks for the office.',
    ),
    FashionStyleItem(
      name: 'Evening Elegance',
      imagePath:
          'assets/images/fashion_styles/formal2.jpg', // Changed to asset path
      description: 'Sophisticated gowns and suits for special occasions.',
    ),
  ];

  static final List<FashionStyleItem> bohemianStyles = [
    FashionStyleItem(
      name: 'Free-Spirited Flow',
      imagePath:
          'assets/images/fashion_styles/boho1.jpg', // Changed to asset path
      description:
          'Loose, flowing fabrics, earthy tones, and natural textures.',
    ),
    FashionStyleItem(
      name: 'Festival Ready',
      imagePath:
          'assets/images/fashion_styles/boho2.jpg', // Changed to asset path
      description: 'Vibrant prints, fringe, and artisanal accessories.',
    ),
  ];

  static final List<FashionStyleItem> streetwearStyles = [
    FashionStyleItem(
      name: 'Urban Edge',
      imagePath:
          'assets/images/fashion_styles/streetwear1.jpg', // Changed to asset path
      description:
          'Bold graphics, oversized silhouettes, and statement sneakers.',
    ),
    FashionStyleItem(
      name: 'Athleisure Fusion',
      imagePath:
          'assets/images/fashion_styles/streetwear2.jpg', // Changed to asset path
      description: 'Comfortable athletic wear meets high fashion.',
    ),
  ];

  static final List<FashionStyleItem> vintageStyles = [
    FashionStyleItem(
      name: 'Retro Glamour (50s/60s)',
      imagePath:
          'assets/images/fashion_styles/vintage1.jpg', // Changed to asset path
      description:
          'Dresses with full skirts, tailored suits, and iconic silhouettes.',
    ),
    FashionStyleItem(
      name: 'Nostalgic Charm',
      imagePath:
          'assets/images/fashion_styles/vintage2.jpg', // Changed to asset path
      description: 'Embracing the unique appeal of fashion from yesteryear.',
    ),
  ];

  static final List<FashionStyleItem> minimalistStyles = [
    FashionStyleItem(
      name: 'Clean Lines & Neutrals',
      imagePath:
          'assets/images/fashion_styles/minimalist1.jpg', // Changed to asset path
      description:
          'Simple, uncluttered designs with a focus on quality and fit.',
    ),
    FashionStyleItem(
      name: 'Understated Elegance',
      imagePath:
          'assets/images/fashion_styles/minimalist2.jpg', // Changed to asset path
      description: 'Sophisticated simplicity with a muted color palette.',
    ),
  ];

  // Helper method to build a section title with a "View All" button.
  Widget _buildSectionTitle(
    BuildContext context,
    String title,
    Widget destinationScreen,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white, // Text color for titles on dark background
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => destinationScreen),
              );
            },
            child: const Text(
              'View All',
              style: TextStyle(color: Colors.blueAccent),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build a category card for designs (e.g., Shirt Design)
  Widget _buildCategoryCard(
    BuildContext context,
    String title,
    IconData icon,
    List<DesignItem> items,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                DesignCategoryScreen(title: title, designItems: items),
          ),
        );
      },
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Colors.blueAccent),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to build a card for "Design", "Fashion", "Style" sections
  Widget _buildStyleCard(
    BuildContext context,
    String title,
    String subtitle,
    String imagePath,
    Widget destinationScreen,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (context) => destinationScreen));
      },
      child: Card(
        elevation: 6, // Slightly higher elevation for prominence
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ), // More rounded
        clipBehavior: Clip.antiAlias, // Ensures image respects border radius
        child: SizedBox(
          // Fixed: Use SizedBox instead of Container for fixed size
          width: 180, // Increased width
          height: 220, // Increased height
          child: Stack(
            // Use Stack to layer image and text
            children: [
              Positioned.fill(
                child: Image.asset(
                  imagePath, // The image to cover the container
                  fit: BoxFit.cover, // Image covers the entire card area
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.grey[300],
                    child: const Icon(
                      Icons.broken_image,
                      color: Colors.grey,
                      size: 50,
                    ),
                  ),
                ),
              ),
              // A semi-transparent gradient overlay for text readability
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    // Fixed withOpacity
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withAlpha(
                          (0.7 * 255).round(),
                        ), // Fixed: withOpacity
                      ],
                    ),
                  ),
                ),
              ),
              // Content (Title and Subtitle)
              Padding(
                padding: const EdgeInsets.all(16.0), // Increased padding
                child: Column(
                  mainAxisAlignment:
                      MainAxisAlignment.end, // Align content to bottom
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 20, // Slightly larger title
                        fontWeight: FontWeight.bold,
                        color: Colors.white, // White text for contrast
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white70, // Slightly less opaque white
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Row for "Design", "Fashion", "Style" cards
  Widget _buildDesignFashionStyleRow(BuildContext context) {
    return SizedBox(
      height: 240, // Adjusted height to accommodate larger cards
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        children: [
          _buildStyleCard(
            context,
            'Design',
            'Explore unique designs',
            'assets/images/design.png', // Image for Design
            const AllDesignCategoriesScreen(),
          ),
          const SizedBox(width: 15),
          _buildStyleCard(
            context,
            'Fashion',
            'Discover latest trends',
            'assets/images/fashion.png', // Image for Fashion
            const TrendsScreen(), // Placeholder, replace with actual Fashion screen
          ),
          const SizedBox(width: 15),
          _buildStyleCard(
            context,
            'Style',
            'Find your personal style',
            'assets/images/style.png', // Image for Style
            const StyleTipsScreen(),
          ),
          const SizedBox(width: 15),
          // Add more cards as needed
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      // Added Container for the background image
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(
            'assets/images/1.png',
          ), // Background image for the entire HomeScreen
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            Colors.black26,
            BlendMode.darken,
          ), // Adjusted for better visibility
        ),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner image at the top of the home screen
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Image.asset(
                  'assets/images/home.png', // Main banner image for home page
                  width: double.infinity,
                  height: 765, // Increased height
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: double.infinity,
                    height: 765, // Increased height
                    color: Colors.blueGrey[100],
                    child: const Center(
                      child: Text(
                        'Fashion Banner',
                        style: TextStyle(color: Colors.blueGrey, fontSize: 18),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // New Toolbar Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(
                    229,
                    255,
                    255,
                    255,
                  ), // Fixed: withOpacity
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: const Color.fromARGB(
                        25,
                        0,
                        0,
                        0,
                      ), // Fixed: withOpacity
                      spreadRadius: 2,
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        // Changed AI Stylist to navigate to AIDesignStudioScreen
                        _buildToolbarItem(
                          context,
                          Icons.auto_awesome,
                          'AI Stylist',
                          const AIDesignStudioScreen(),
                        ),
                        _buildToolbarItem(
                          context,
                          Icons.face_retouching_natural,
                          'Face Shape',
                          const FaceShapeRecommenderScreen(),
                        ),
                        _buildToolbarItem(
                          context,
                          Icons.store,
                          'Salon',
                          const SalonScreen(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search for designs, styles, brands...',
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.grey,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 15,
                        ),
                      ),
                      onSubmitted: (query) {
                        debugPrint('Search query: $query');
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Searching for: $query')),
                        );
                        // TODO: Implement actual search functionality
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Section for Design, Fashion, Style
            _buildSectionTitle(
              context,
              'Explore',
              const AllDesignCategoriesScreen(),
            ),
            _buildDesignFashionStyleRow(context),
            const SizedBox(height: 20),

            // Daily Inspiration Section (AI Tool Bar)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: _buildDailyInspiration(),
            ),
            const SizedBox(height: 20),

            // Section for Categories (e.g., Shirt, Trouser, Neck)
            _buildSectionTitle(
              context,
              'Design Categories',
              const AllDesignCategoriesScreen(),
            ),
            SizedBox(
              height: 180, // Height for the design categories row
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                children: [
                  _buildCategoryCard(
                    context,
                    'Shirt Design',
                    Icons.checkroom,
                    shirtDesigns,
                  ),
                  const SizedBox(width: 15),
                  _buildCategoryCard(
                    context,
                    'Trouser Design',
                    Icons.checkroom,
                    trouserDesigns,
                  ),
                  const SizedBox(width: 15),
                  _buildCategoryCard(
                    context,
                    'Shirt Neck Design',
                    Icons.cut,
                    shirtNeckDesigns,
                  ),
                  const SizedBox(width: 15),
                  // Add more design categories as needed
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Section for Fashion Styles (e.g., Casual, Formal)
            _buildSectionTitle(
              context,
              'Fashion Styles',
              const AllFashionStyleCategoriesScreen(),
            ),
            SizedBox(
              height: 180, // Height for the fashion styles row
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                children: [
                  HomeScreen._buildFashionStyleCategoryCard(
                    // Fixed: Call static method
                    context,
                    'Casual',
                    Icons.emoji_people,
                    casualStyles,
                  ),
                  const SizedBox(width: 15),
                  HomeScreen._buildFashionStyleCategoryCard(
                    // Fixed: Call static method
                    context,
                    'Formal',
                    Icons.business_center,
                    formalStyles,
                  ),
                  const SizedBox(width: 15),
                  HomeScreen._buildFashionStyleCategoryCard(
                    // Fixed: Call static method
                    context,
                    'Bohemian',
                    Icons.flare,
                    bohemianStyles,
                  ),
                  const SizedBox(width: 15),
                  HomeScreen._buildFashionStyleCategoryCard(
                    // Fixed: Call static method
                    context,
                    'Streetwear',
                    Icons.directions_run,
                    streetwearStyles,
                  ),
                  const SizedBox(width: 15),
                  HomeScreen._buildFashionStyleCategoryCard(
                    // Fixed: Call static method
                    context,
                    'Vintage',
                    Icons.timer,
                    vintageStyles,
                  ),
                  const SizedBox(width: 15),
                  HomeScreen._buildFashionStyleCategoryCard(
                    // Fixed: Call static method
                    context,
                    'Minimalist',
                    Icons.line_style,
                    minimalistStyles,
                  ),
                  const SizedBox(width: 15),
                  // Add more fashion styles as needed
                ],
              ),
            ),
            const SizedBox(height: 20),

            // New Arrivals Section
            _buildSectionTitle(
              context,
              'New Arrivals',
              const ShopScreen(),
            ), // Link to ShopScreen
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: _buildNewArrivals(),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Helper method to create a section title.
  // Removed duplicate _buildSectionTitle method.
  // The existing one is now correctly used by passing the destination screen.

  // Helper method to build a toolbar item (icon + text)
  Widget _buildToolbarItem(
    BuildContext context,
    IconData icon,
    String label,
    Widget destinationScreen,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (context) => destinationScreen));
        },
        child: Column(
          children: [
            Icon(icon, size: 30, color: Colors.blueAccent),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to build daily inspiration section.
  Widget _buildDailyInspiration() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white, // White card background for inspiration
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha(
              (0.2 * 255).round(),
            ), // Fixed: withOpacity
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              // Changed to Image.asset
              'assets/images/inspiration_placeholder.png', // Placeholder asset for inspiration
              height: 80,
              width: 80,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 80,
                width: 80,
                color: Colors.grey[300],
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Daily Dose of Style!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Discover new outfits and trends every day.',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: () {
                    // Handle view inspiration
                  },
                  icon: const Icon(Icons.arrow_forward_ios, size: 16),
                  label: const Text('View Inspiration'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent, // Blue button
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build new arrivals section.
  Widget _buildNewArrivals() {
    return GridView.count(
      shrinkWrap:
          true, // Important to make GridView work inside SingleChildScrollView
      physics:
          const NeverScrollableScrollPhysics(), // Disable GridView's own scrolling
      crossAxisCount: 2, // Two items per row
      crossAxisSpacing: 15,
      mainAxisSpacing: 15,
      childAspectRatio: 0.75, // Adjust aspect ratio for better card display
      children: [
        _buildProductCard(
          'Stylish Dress',
          '€59.99',
          'assets/images/new_arrivals/dress.jpg',
        ), // Placeholder asset
        _buildProductCard(
          'Modern Jacket',
          '€89.99',
          'assets/images/new_arrivals/jacket.jpg',
        ), // Placeholder asset
        _buildProductCard(
          'Accessory Set',
          '€29.99',
          'assets/images/new_arrivals/accessories.jpg',
        ), // Placeholder asset
        _buildProductCard(
          'Comfortable Shoes',
          '€49.99',
          'assets/images/new_arrivals/shoes.jpg',
        ), // Placeholder asset
      ],
    );
  }

  // Helper method to build a product card.
  Widget _buildProductCard(String name, String price, String imagePath) {
    // Changed imageUrl to imagePath
    return Container(
      decoration: BoxDecoration(
        color: Colors.white, // White card background
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            // Corrected from BoxBoxShadow
            color: const Color.fromARGB(
              51,
              128,
              128,
              128,
            ), // Fixed: withOpacity
            spreadRadius: 2,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
            child: Image.asset(
              // Changed to Image.asset
              imagePath, // Now uses asset path
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: double.infinity,
                color: Colors.grey[300],
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.black87,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Text(
              price,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.blueAccent, // Blue price text
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build a category card for fashion styles
  // Moved from AllFashionStyleCategoriesScreen to HomeScreen
  static Widget _buildFashionStyleCategoryCard(
    // Made static to be accessible from HomeScreen
    BuildContext context,
    String title,
    IconData icon,
    List<FashionStyleItem> items,
  ) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                FashionStyleCategoryScreen(title: title, styleItems: items),
          ),
        );
      },
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50, color: Colors.blueAccent),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Defined CommunityScreen as a StatelessWidget
class CommunityScreen extends StatelessWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Community'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.people_alt, size: 80, color: Colors.blueAccent),
              SizedBox(height: 20),
              Text(
                'Welcome to the Fashion Community!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              Text(
                'Connect with other fashion enthusiasts, share your styles, and get inspiration. Features like forums, live chats, and style challenges are coming soon!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Screen for designers to view their uploaded designs
class MyDesignsScreen extends StatelessWidget {
  const MyDesignsScreen({super.key});

  // Sample data for designer's uploaded designs
  static final List<DesignItem> _designerUploads = [
    DesignItem(type: 'image', path: 'assets/images/designs/shirts/shirt1.jpg'),
    DesignItem(
      type: 'video',
      path: 'assets/videos/shirts/shirt_video1.mp4',
      thumbnailPath: 'assets/images/video_thumbnail_shirt1.jpg',
    ),
    DesignItem(
      type: 'image',
      path: 'assets/images/designs/trousers/trouser1.jpg',
    ),
    DesignItem(type: 'image', path: 'assets/images/designs/necks/neck1.jpg'),
    // Add more dummy designs here
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Designs'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: _designerUploads.isEmpty
          ? const Center(
              child: Text(
                'You haven\'t uploaded any designs yet. Start creating!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16.0),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16.0,
                mainAxisSpacing: 16.0,
                childAspectRatio: 0.75,
              ),
              itemCount: _designerUploads.length,
              itemBuilder: (context, index) {
                final item = _designerUploads[index];
                return Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              item.type == 'image'
                                  ? item.path
                                  : (item.thumbnailPath ??
                                        'assets/images/video_placeholder.png'),
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    color: Colors.grey[300],
                                    child: const Icon(
                                      Icons.broken_image,
                                      color: Colors.grey,
                                    ),
                                  ),
                            ),
                            if (item.type == 'video')
                              Center(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color.fromARGB(138, 0, 0, 0),
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.play_circle_fill,
                                      color: Colors.white,
                                      size: 40,
                                    ),
                                    onPressed: () {
                                      debugPrint('Play video: ${item.path}');
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Playing video: ${item.path}',
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          item.path.split('/').last.split('.').first,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: IconButton(
                          icon: const Icon(
                            Icons.edit,
                            color: Colors.blueAccent,
                          ),
                          onPressed: () {
                            debugPrint('Edit design: ${item.path}');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Editing design: ${item.path}'),
                              ),
                            );
                            // TODO: Navigate to an edit screen for this design
                          },
                          tooltip: 'Edit Design',
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

// Generic screen for uploading designs/videos
class DesignerUploadScreen extends StatelessWidget {
  const DesignerUploadScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload Design'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cloud_upload,
                size: 100,
                color: Colors.blueAccent,
              ),
              const SizedBox(height: 20),
              const Text(
                'Here you can upload your new designs or videos!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    debugPrint('Select Image tapped');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Image selection feature coming soon!'),
                      ),
                    );
                    // TODO: Implement image picker
                  },
                  icon: const Icon(Icons.image),
                  label: const Text('Select Image'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    debugPrint('Select Video tapped');
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Video selection feature coming soon!'),
                      ),
                    );
                    // TODO: Implement video picker
                  },
                  icon: const Icon(Icons.video_file),
                  label: const Text('Select Video'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Your uploaded designs will be visible in the "My Designs" section of your profile.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Enhanced ProfileScreen widget.
class ProfileScreen extends StatefulWidget {
  final String? loggedInUserEmail; // Accept logged-in user email

  const ProfileScreen({super.key, this.loggedInUserEmail});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

  // User data from in-memory storage
  String _currentFullName = "Guest User";
  String _currentEmail = "guest@example.com";
  String _currentPhoneNumber = "N/A";
  String _currentAddress = "N/A";
  String _currentUserRole = "Explorer"; // Default role if not found

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() {
    if (widget.loggedInUserEmail != null &&
        _userProfiles.containsKey(widget.loggedInUserEmail)) {
      final userData = _userProfiles[widget.loggedInUserEmail!]!;
      _currentFullName = userData['fullName'] ?? "Guest User";
      _currentEmail = userData['email'] ?? "guest@example.com";
      _currentPhoneNumber = userData['phoneNumber'] ?? "N/A";
      _currentAddress = userData['address'] ?? "N/A";
      _currentUserRole = userData['role'] ?? "Explorer";
    }

    _fullNameController.text = _currentFullName;
    _emailController.text = _currentEmail;
    _phoneController.text = _currentPhoneNumber;
    _addressController.text = _currentAddress;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose(); // Disposed the address controller
    super.dispose();
  }

  void _saveProfileChanges() {
    if (_profileFormKey.currentState!.validate()) {
      setState(() {
        _currentFullName = _fullNameController.text;
        _currentPhoneNumber = _phoneController.text;
        _currentAddress = _addressController.text;

        // Update in-memory map
        if (widget.loggedInUserEmail != null) {
          _userProfiles[widget.loggedInUserEmail!] = {
            'fullName': _currentFullName,
            'email': _currentEmail,
            'password':
                _userProfiles[widget
                    .loggedInUserEmail!]!['password'], // Keep existing password
            'role': _currentUserRole,
            'phoneNumber': _currentPhoneNumber,
            'address': _currentAddress,
          };
        }
      });
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile changes saved!')));
      debugPrint(
        'Profile saved: $_currentFullName, $_currentEmail, $_currentPhoneNumber, $_currentAddress',
      );
    }
  }

  void _logout() {
    // Clear the simulated logged-in user
    _loggedInUserEmail = null;
    debugPrint('User logged out.');
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const AuthScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Profile Picture and Role
            Stack(
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: const AssetImage(
                    // Changed to AssetImage
                    'assets/images/profile_placeholder.png', // Placeholder asset for profile image
                  ),
                  onBackgroundImageError: (exception, stackTrace) {
                    debugPrint('Error loading profile image: $exception');
                  },
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: () {
                      debugPrint('Edit profile picture tapped');
                      // In a real app, open image picker
                    },
                    child: const CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.blueAccent,
                      child: Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _currentFullName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontSize: 24),
                ),
                const SizedBox(width: 8),
                // Display role with a badge-like appearance
                Chip(
                  label: Text(_currentUserRole),
                  backgroundColor: _currentUserRole == 'Designer'
                      ? Colors.blueAccent
                      : Colors.grey,
                  labelStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Text(
              _currentEmail,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 30),

            // Account Information Section
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Account Information',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const Divider(height: 20, thickness: 1),
            Form(
              key: _profileFormKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _fullNameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      labelStyle: TextStyle(
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                      prefixIcon: const Icon(
                        Icons.person,
                        color: Colors.blueAccent,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Colors.blueAccent,
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your full name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    readOnly: true, // Email usually not editable directly here
                    decoration: InputDecoration(
                      labelText: 'Email',
                      labelStyle: TextStyle(
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                      prefixIcon: const Icon(
                        Icons.email,
                        color: Colors.blueAccent,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      fillColor: Colors.grey[100],
                      filled: true,
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Phone Number',
                      labelStyle: TextStyle(
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                      prefixIcon: const Icon(
                        Icons.phone,
                        color: Colors.blueAccent,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Colors.blueAccent,
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your phone number';
                      }
                      // Basic phone number validation (can be more robust)
                      if (!RegExp(r'^\+?[0-9]{10,15}$').hasMatch(value)) {
                        return 'Please enter a valid phone number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Address',
                      labelStyle: TextStyle(
                        color: Theme.of(context).textTheme.bodyMedium?.color,
                      ),
                      prefixIcon: const Icon(
                        Icons.location_on,
                        color: Colors.blueAccent,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: Colors.blueAccent,
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saveProfileChanges,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Designer-specific features
            if (_currentUserRole == 'Designer') ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Designer Tools',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Divider(height: 20, thickness: 1),
              _buildProfileListTile(context, Icons.palette, 'My Designs', () {
                debugPrint('My Designs tapped');
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const MyDesignsScreen(),
                  ),
                );
              }),
              _buildProfileListTile(
                context,
                Icons.post_add,
                'Add New Design Post',
                () {
                  debugPrint('Add New Design Post tapped');
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const DesignerUploadScreen(),
                    ),
                  );
                },
              ),
              _buildProfileListTile(
                context,
                Icons.video_call,
                'Upload Design Video',
                () {
                  debugPrint('Upload Design Video tapped');
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const DesignerUploadScreen(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 30),
            ],

            // Other Sections
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'App Sections',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const Divider(height: 20, thickness: 1),
            _buildProfileListTile(context, Icons.history, 'Order History', () {
              debugPrint('Order History tapped');
              // Navigate to Order History screen
            }),
            _buildProfileListTile(
              context,
              Icons.favorite_border,
              'Saved Items',
              () {
                debugPrint('Saved Items tapped');
                // Navigate to Saved Items/Wishlist screen
              },
            ),
            _buildProfileListTile(context, Icons.settings, 'Settings', () {
              debugPrint('Settings tapped');
              // Navigate to Settings screen
            }),
            _buildProfileListTile(
              context,
              Icons.lock_reset,
              'Change Password',
              () {
                debugPrint('Change Password tapped');
                // In a real app, navigate to change password screen.
                // This requires backend integration for secure password updates.
              },
            ),
            _buildProfileListTile(
              context,
              Icons.privacy_tip,
              'Privacy Policy',
              () {
                debugPrint('Privacy Policy tapped');
                // Open Privacy Policy
              },
            ),
            _buildProfileListTile(
              context,
              Icons.description,
              'Terms of Service',
              () {
                debugPrint('Terms of Service tapped');
                // Open Terms of Service
              },
            ),
            const SizedBox(height: 40),

            // Logout Button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text(
                  'Logout',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red, width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to build consistent list tiles for profile sections
  Widget _buildProfileListTile(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Icon(icon, color: Colors.blueAccent),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey,
        ),
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      ),
    );
  }
}

// AIDesignStudioScreen - For generating fashion designs on 3D body models (simulated)
class AIDesignStudioScreen extends StatefulWidget {
  const AIDesignStudioScreen({super.key});

  @override
  State<AIDesignStudioScreen> createState() => _AIDesignStudioScreenState();
}

class _AIDesignStudioScreenState extends State<AIDesignStudioScreen> {
  String _selectedBodyType = 'female'; // Default selected body type
  final TextEditingController _designPromptController = TextEditingController();
  String? _generatedImageUrl;
  String? _previousGeneratedImageUrl; // For undo functionality
  bool _isLoading = false;
  String _errorMessage = '';

  // Asset paths for different body types
  final Map<String, String> _bodyTypeImages = {
    'male': 'assets/images/body_male.png',
    'female': 'assets/images/body_female.png',
    'child': 'assets/images/body_child.png',
    'aged': 'assets/images/body_aged.png',
  };

  @override
  void dispose() {
    _designPromptController.dispose();
    super.dispose();
  }

  Future<void> _generateDesign() async {
    if (_designPromptController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter a design description.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
      _previousGeneratedImageUrl = _generatedImageUrl; // Save current for undo
      _generatedImageUrl = null; // Clear current image
    });

    final String prompt =
        "A 3D model of an $_selectedBodyType human body wearing a '${_designPromptController.text}'. The image should be a realistic fashion design concept, with clear details of the clothing and pattern. The background should be simple and clean.";

    // Gemini API call for image generation
    const String apiKey = ""; // Canvas will provide this at runtime
    const String apiUrl =
        "https://generativelanguage.googleapis.com/v1beta/models/imagen-3.0-generate-002:predict?key=$apiKey";

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'instances': {'prompt': prompt},
          'parameters': {"sampleCount": 1},
        }),
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['predictions'] != null && result['predictions'].isNotEmpty) {
          final String base64Image =
              result['predictions'][0]['bytesBase64Encoded'];
          setState(() {
            _generatedImageUrl = 'data:image/png;base64,$base64Image';
          });
        } else {
          setState(() {
            _errorMessage = 'Failed to get image predictions from AI.';
          });
        }
      } else {
        setState(() {
          _errorMessage =
              'AI API Error: ${response.statusCode} - ${response.body}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An error occurred: $e';
      });
      debugPrint('Error generating image: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _undoLastDesign() {
    setState(() {
      _generatedImageUrl = _previousGeneratedImageUrl;
      _previousGeneratedImageUrl = null; // Clear previous after undo
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Design Studio'),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Body Type Selection
            const Text(
              '1. Select Body Type:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _bodyTypeImages.entries.map((entry) {
                  final bodyType = entry.key;
                  final imagePath = entry.value;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedBodyType = bodyType;
                      });
                    },
                    child: Card(
                      elevation: _selectedBodyType == bodyType ? 8 : 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: _selectedBodyType == bodyType
                              ? Colors.blueAccent
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          children: [
                            Image.asset(
                              imagePath,
                              width: 80,
                              height: 80,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    width: 80,
                                    height: 80,
                                    color: Colors.grey[300],
                                    child: const Icon(
                                      Icons.person,
                                      color: Colors.grey,
                                    ),
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              bodyType.capitalize(), // Capitalize first letter
                              style: TextStyle(
                                fontWeight: _selectedBodyType == bodyType
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: _selectedBodyType == bodyType
                                    ? Colors.blueAccent
                                    : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // Design Prompt Input
            const Text(
              '2. Describe Your Design:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _designPromptController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText:
                    'e.g., "a red floral shirt with long sleeves and a round neck", "a blue striped dress with a flowing skirt", "a traditional Pakistani shalwar kameez with intricate embroidery"',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
            ),
            const SizedBox(height: 20),

            // Generate Button
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _generateDesign,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_isLoading ? 'Generating...' : 'Generate Design'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 10),
            // Undo Button
            if (_generatedImageUrl != null &&
                _previousGeneratedImageUrl != null)
              OutlinedButton.icon(
                onPressed: _undoLastDesign,
                icon: const Icon(Icons.undo),
                label: const Text('Undo'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.blueAccent,
                  side: const BorderSide(color: Colors.blueAccent),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            const SizedBox(height: 20),

            // Error Message Display
            if (_errorMessage.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10.0),
                child: Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              ),

            // Generated Image Display
            if (_generatedImageUrl != null)
              Column(
                children: [
                  const Text(
                    'Your Generated Design:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.memory(
                      base64Decode(_generatedImageUrl!.split(',').last),
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 200,
                        color: Colors.grey[300],
                        child: const Center(
                          child: Text('Failed to load image'),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Note: This is an AI-generated concept image. For real-time 3D manipulation and advanced physics, specialized 3D engines and models are required.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            if (_generatedImageUrl == null &&
                !_isLoading &&
                _errorMessage.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.blue.withAlpha(
                    (0.05 * 255).round(),
                  ), // Fixed: withOpacity
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.blueAccent.withAlpha((0.2 * 255).round()),
                  ), // Fixed: withOpacity
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      size: 40,
                      color: Colors.blueAccent,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Enter your design idea above and select a body type to see it come to life!',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.black87),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Extension to capitalize first letter of a string
extension StringExtension on String {
  String capitalize() {
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}
