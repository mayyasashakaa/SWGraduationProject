import 'package:flutter/material.dart';
import 'login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController controller = PageController();
  int currentPage = 0;

  final List<Map<String, dynamic>> pages = [
    {
      "icon": Icons.fitness_center,
      "title": "Track Your Fitness",
      "subtitle": "Monitor workouts, meals and progress easily.",
    },
    {
      "icon": Icons.restaurant_menu,
      "title": "Smart Meal Plans",
      "subtitle": "Get personalized nutrition plans.",
    },
    {
      "icon": Icons.emoji_events,
      "title": "Achieve Your Goals",
      "subtitle": "Lose weight or build muscle faster.",
    },
  ];

  void nextPage() {
    if (currentPage < pages.length - 1) {
      controller.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => LoginScreen()),
      );
    }
  }

  void skip() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),

            child: Column(
              children: [
                /// Skip Button
                Align(
                  alignment: Alignment.topRight,
                  child: TextButton(
                    onPressed: skip,
                    child: const Text(
                      "Skip",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),

                /// Pages
                Expanded(
                  child: PageView.builder(
                    controller: controller,
                    itemCount: pages.length,

                    onPageChanged: (index) {
                      setState(() {
                        currentPage = index;
                      });
                    },

                    itemBuilder: (context, index) {
                      final page = pages[index];

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),

                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            /// Animated Icon
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 400),
                              height: 180,
                              width: 180,

                              decoration: BoxDecoration(
                                color: const Color(0xFF3ECF8E).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(100),
                              ),

                              child: Icon(
                                page["icon"],
                                size: 90,
                                color: const Color(0xFF3ECF8E),
                              ),
                            ),

                            const SizedBox(height: 50),

                            /// Title
                            Text(
                              page["title"],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 15),

                            /// Subtitle
                            Text(
                              page["subtitle"],
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors.black54,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                /// Indicators
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    pages.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.symmetric(horizontal: 4),

                      width: currentPage == index ? 22 : 8,
                      height: 8,

                      decoration: BoxDecoration(
                        color: currentPage == index
                            ? const Color(0xFF3ECF8E)
                            : Colors.grey.shade300,

                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 35),

                /// Next Button
                GestureDetector(
                  onTap: nextPage,
                  child: Container(
                    width: 70,
                    height: 70,

                    decoration: const BoxDecoration(
                      color: Color(0xFF3ECF8E),
                      shape: BoxShape.circle,
                    ),

                    child: Icon(
                      currentPage == pages.length - 1
                          ? Icons.check
                          : Icons.arrow_forward,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
