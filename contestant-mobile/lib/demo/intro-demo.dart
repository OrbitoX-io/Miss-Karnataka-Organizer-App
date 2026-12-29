// import 'dart:ui';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:smooth_page_indicator/smooth_page_indicator.dart';

// // ---------------------------------------------------------------------------
// // Data Model for each onboarding page
// // ---------------------------------------------------------------------------
// class OnboardingPageData {
//   final String title;
//   final String subtitle;
//   final IconData icon;
//   final List<Color> gradientColors;
//   final List<Widget> floatingWidgets;

//   const OnboardingPageData({
//     required this.title,
//     required this.subtitle,
//     required this.icon,
//     required this.gradientColors,
//     required this.floatingWidgets,
//   });
// }

// // ---------------------------------------------------------------------------
// // Main Onboarding Screen
// // ---------------------------------------------------------------------------
// class OnboardingScreen extends StatefulWidget {
//   const OnboardingScreen({super.key});

//   @override
//   State<OnboardingScreen> createState() => _OnboardingScreenState();
// }

// class _OnboardingScreenState extends State<OnboardingScreen> {
//   final PageController _pageController = PageController();
//   int _currentPage = 0;

//   // Example data mimicking your reference images
//   final List<OnboardingPageData> _pages = [
//     OnboardingPageData(
//       title: "Your AI Keyboard\nfor Everything",
//       subtitle:
//           "Write smarter, complete tasks, and automate your workflow from one place.",
//       icon: Icons.keyboard_alt_outlined,
//       gradientColors: [const Color(0xFFE8D7FF), const Color(0xFFFDE8F0)],
//       floatingWidgets: const [
//         FloatingIcon(
//             icon: Icons.mail_outline,
//             color: Colors.redAccent,
//             top: 60,
//             left: 30),
//         FloatingIcon(
//             icon: Icons.note_outlined,
//             color: Colors.black87,
//             top: 40,
//             right: 40),
//         FloatingIcon(
//             icon: Icons.grid_view_rounded,
//             color: Colors.teal,
//             top: 150,
//             left: 20),
//       ],
//     ),
//     OnboardingPageData(
//       title: "AI Tools Everyday\nProductivity",
//       subtitle:
//           "Enjoy seamless AI-powered writing & productivity across your favorite apps.",
//       icon: Icons.auto_awesome_outlined,
//       gradientColors: [const Color(0xFFD7E8FF), const Color(0xFFE8F7FF)],
//       floatingWidgets: const [
//         FloatingIcon(
//             icon: Icons.mail_outline, color: Colors.purple, top: 50, left: 50),
//         FloatingIcon(
//             icon: Icons.code, color: Colors.orange, top: 120, right: 30),
//         FloatingIcon(
//             icon: Icons.calendar_today,
//             color: Colors.green,
//             top: 20,
//             right: 80),
//       ],
//     ),
//     OnboardingPageData(
//       title: "Create More with\nSmart AI Actions",
//       subtitle:
//           "Build custom actions, personalize workflows, and simplify everyday tasks.",
//       icon: Icons.bolt_outlined,
//       gradientColors: [const Color(0xFFFFE8D7), const Color(0xFFFFF5E8)],
//       floatingWidgets: const [
//         FloatingIcon(
//             icon: Icons.auto_fix_high, color: Colors.pink, top: 70, left: 40),
//         FloatingIcon(
//             icon: Icons.favorite, color: Colors.red, top: 110, right: 50),
//         FloatingIcon(icon: Icons.star, color: Colors.amber, top: 20, right: 20),
//       ],
//     ),
//   ];

//   @override
//   void dispose() {
//     _pageController.dispose();
//     super.dispose();
//   }

//   void _onPageChanged(int index) {
//     setState(() => _currentPage = index);
//   }

//   void _nextPage() {
//     if (_currentPage < _pages.length - 1) {
//       _pageController.nextPage(
//         duration: const Duration(milliseconds: 500),
//         curve: Curves.easeOutCubic,
//       );
//     } else {
//       _completeOnboarding();
//     }
//   }

//   void _completeOnboarding() {
//     // TODO: Navigate to your HomeScreen or next flow
//     ScaffoldMessenger.of(context).showSnackBar(
//       const SnackBar(content: Text('Onboarding Complete! 🎉')),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: Stack(
//         children: [
//           // Animated background gradient that shifts per page
//           AnimatedContainer(
//             duration: const Duration(milliseconds: 600),
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: _pages[_currentPage].gradientColors,
//               ),
//             ),
//           ),

//           // PageView with parallax effect
//           PageView.builder(
//             controller: _pageController,
//             onPageChanged: _onPageChanged,
//             itemCount: _pages.length,
//             itemBuilder: (context, index) {
//               return _OnboardingPageWidget(
//                 data: _pages[index],
//                 pageController: _pageController,
//                 index: index,
//               );
//             },
//           ),

//           // Bottom controls (indicator + button)
//           Positioned(
//             left: 0,
//             right: 0,
//             bottom: 60,
//             child: Column(
//               children: [
//                 // Animated Page Indicator
//                 SmoothPageIndicator(
//                   controller: _pageController,
//                   count: _pages.length,
//                   effect: const ExpandingDotsEffect(
//                     dotHeight: 8,
//                     dotWidth: 8,
//                     activeDotColor: Colors.black87,
//                     dotColor: Colors.black26,
//                     expansionFactor: 3,
//                     spacing: 6,
//                   ),
//                 ),
//                 const SizedBox(height: 40),
//                 // Primary Action Button
//                 Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 32),
//                   child: GestureDetector(
//                     onTap: _nextPage,
//                     child: Container(
//                       height: 56,
//                       width: double.infinity,
//                       decoration: BoxDecoration(
//                         color: Colors.black,
//                         borderRadius: BorderRadius.circular(30),
//                         boxShadow: [
//                           BoxShadow(
//                             color: Colors.black.withOpacity(0.2),
//                             blurRadius: 20,
//                             offset: const Offset(0, 8),
//                           ),
//                         ],
//                       ),
//                       child: Center(
//                         child: Text(
//                           _currentPage == _pages.length - 1
//                               ? 'Get Started'
//                               : 'Continue',
//                           style: const TextStyle(
//                             color: Colors.white,
//                             fontSize: 16,
//                             fontWeight: FontWeight.w600,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//                 const SizedBox(height: 16),
//                 // Secondary "Skip" action
//                 TextButton(
//                   onPressed: _completeOnboarding,
//                   child: Text(
//                     'Skip for Now',
//                     style: TextStyle(
//                       color: Colors.black.withOpacity(0.6),
//                       fontWeight: FontWeight.w500,
//                     ),
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// // ---------------------------------------------------------------------------
// // Individual Page Widget with Parallax & Floating Icons
// // ---------------------------------------------------------------------------
// class _OnboardingPageWidget extends StatelessWidget {
//   final OnboardingPageData data;
//   final PageController pageController;
//   final int index;

//   const _OnboardingPageWidget({
//     required this.data,
//     required this.pageController,
//     required this.index,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return AnimatedBuilder(
//       animation: pageController,
//       builder: (context, child) {
//         // Parallax calculation
//         double pageOffset = 0;
//         if (pageController.hasClients &&
//             pageController.position.haveDimensions) {
//           pageOffset = pageController.page! - index;
//         }
//         final parallaxOffset = pageOffset * 100;

//         return Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 24),
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             children: [
//               const Spacer(flex: 3),
//               // Artwork Area with floating icons & glass card
//               SizedBox(
//                 height: 320,
//                 child: Stack(
//                   clipBehavior: Clip.none,
//                   alignment: Alignment.center,
//                   children: [
//                     // Floating decorative icons (parallax)
//                     ...data.floatingWidgets.map((widget) {
//                       if (widget is FloatingIcon) {
//                         return Positioned(
//                           top: widget.top,
//                           left: widget.left,
//                           right: widget.right,
//                           child: Transform.translate(
//                             offset: Offset(0, parallaxOffset * 0.4),
//                             child: _FloatingIconWidget(icon: widget),
//                           ),
//                         );
//                       }
//                       return const SizedBox.shrink();
//                     }),

//                     // Main Glassmorphic Card
//                     Transform.translate(
//                       offset: Offset(0, parallaxOffset * 0.15),
//                       child: GlassCard(
//                         child: Column(
//                           mainAxisSize: MainAxisSize.min,
//                           children: [
//                             Icon(
//                               data.icon,
//                               size: 72,
//                               color: Colors.black87,
//                             ),
//                             const SizedBox(height: 12),
//                             Container(
//                               padding: const EdgeInsets.symmetric(
//                                 horizontal: 16,
//                                 vertical: 8,
//                               ),
//                               decoration: BoxDecoration(
//                                 color: Colors.black.withOpacity(0.05),
//                                 borderRadius: BorderRadius.circular(20),
//                               ),
//                               child: const Text(
//                                 "AI Powered",
//                                 style: TextStyle(
//                                   fontWeight: FontWeight.w600,
//                                   fontSize: 12,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const Spacer(flex: 2),

//               // Text Content
//               Text(
//                 data.title,
//                 textAlign: TextAlign.center,
//                 style: GoogleFonts.inter(
//                   fontSize: 32,
//                   fontWeight: FontWeight.bold,
//                   color: Colors.black87,
//                   height: 1.2,
//                 ),
//               ),
//               const SizedBox(height: 16),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 16),
//                 child: Text(
//                   data.subtitle,
//                   textAlign: TextAlign.center,
//                   style: TextStyle(
//                     fontSize: 15,
//                     color: Colors.black.withOpacity(0.6),
//                     height: 1.5,
//                   ),
//                 ),
//               ),
//               const Spacer(flex: 5),
//             ],
//           ),
//         );
//       },
//     );
//   }
// }

// // ---------------------------------------------------------------------------
// // Helper Widgets
// // ---------------------------------------------------------------------------

// /// A simple glassmorphism card using BackdropFilter
// class GlassCard extends StatelessWidget {
//   final Widget child;

//   const GlassCard({super.key, required this.child});

//   @override
//   Widget build(BuildContext context) {
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(32),
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
//         child: Container(
//           padding: const EdgeInsets.all(32),
//           decoration: BoxDecoration(
//             color: Colors.white.withOpacity(0.4),
//             borderRadius: BorderRadius.circular(32),
//             border: Border.all(
//               color: Colors.white.withOpacity(0.6),
//               width: 1.5,
//             ),
//           ),
//           child: child,
//         ),
//       ),
//     );
//   }
// }

// /// Data class for floating icons
// class FloatingIcon extends StatelessWidget {
//   final IconData icon;
//   final Color color;
//   final double? top;
//   final double? left;
//   final double? right;

//   const FloatingIcon({
//     super.key,
//     required this.icon,
//     required this.color,
//     this.top,
//     this.left,
//     this.right,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return const SizedBox.shrink();
//   }
// }

// /// Actual widget that renders the floating icon inside a frosted circle
// class _FloatingIconWidget extends StatelessWidget {
//   final FloatingIcon icon;

//   const _FloatingIconWidget({required this.icon});

//   @override
//   Widget build(BuildContext context) {
//     return ClipOval(
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
//         child: Container(
//           width: 64,
//           height: 64,
//           decoration: BoxDecoration(
//             color: Colors.white.withOpacity(0.5),
//             shape: BoxShape.circle,
//             border: Border.all(color: Colors.white.withOpacity(0.8), width: 1),
//           ),
//           child: Icon(icon.icon, color: icon.color, size: 28),
//         ),
//       ),
//     );
//   }
// }
