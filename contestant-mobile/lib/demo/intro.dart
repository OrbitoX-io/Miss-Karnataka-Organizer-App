// import 'dart:async';
// import 'dart:math' as math;
// import 'dart:ui';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';

// void main() {
//   WidgetsFlutterBinding.ensureInitialized();
//   SystemChrome.setSystemUIOverlayStyle(
//     const SystemUiOverlayStyle(
//       statusBarColor: Colors.transparent,
//       statusBarIconBrightness: Brightness.dark,
//     ),
//   );
//   runApp(const MissKarnatakaApp());
// }

// // ═════════════════════════════════════════════════════════════════════════════
// // APP ROOT
// // ═════════════════════════════════════════════════════════════════════════════
// class MissKarnatakaApp extends StatelessWidget {
//   const MissKarnatakaApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       title: 'Miss Karnataka Organizer',
//       debugShowCheckedModeBanner: false,
//       theme: ThemeData(
//         brightness: Brightness.light,
//         scaffoldBackgroundColor: MkColors.mist,
//         fontFamily: 'SF Pro Display',
//         useMaterial3: true,
//       ),
//       home: const MkHomeScreen(),
//     );
//   }
// }

// // ═════════════════════════════════════════════════════════════════════════════
// // DESIGN TOKENS (Aligned with repo's Pastel Couture palette)
// // ═════════════════════════════════════════════════════════════════════════════
// class MkColors {
//   static const Color ink = Color(0xFF14141C);
//   static const Color primaryInk = Color(0xFF14141C);
//   static const Color muted = Color(0xFF6B7080);
//   static const Color mist = Color(0xFFF4F6FC);
//   static const Color surface = Color(0xFFFFFFFF);

//   static const Color periwinkle = Color(0xFF6675FF);
//   static const Color softViolet = Color(0xFF8E6BFF);
//   static const Color violet = Color(0xFF8E6BFF);
//   static const Color pearlLavender = Color(0xFFD9C7FF);
//   static const Color lavender = Color(0xFFD9C7FF);
//   static const Color sky = Color(0xFFC4E2FF);
//   static const Color blush = Color(0xFFFFD4EC);
//   static const Color peach = Color(0xFFFFB899);
//   static const Color champagne = Color(0xFFF7E7C6);
//   static const Color scrim = Color(0xFF14141C);
//   static const Color liveRed = Color(0xFFFF4D6D);
// }

// class MkMotion {
//   static const Duration fast = Duration(milliseconds: 160);
//   static const Duration normal = Duration(milliseconds: 320);
//   static const Duration page = Duration(milliseconds: 560);
//   static const Curve easeLuminous = Curves.easeOutCubic;
//   static const Curve easeSoft = Curves.easeOutQuart;
//   static const Curve easeSpring = Curves.easeOutBack;
// }

// // ═════════════════════════════════════════════════════════════════════════════
// // DATA MODELS (Mirrors repo's PublicModels / HomeDashboardData)
// // ═════════════════════════════════════════════════════════════════════════════
// class MkTaskItem {
//   final String id;
//   final String title;
//   final String subtitle;
//   final String actionLabel;
//   final String routePath;
//   final bool weightCritical;
//   bool done;

//   MkTaskItem({
//     required this.id,
//     required this.title,
//     required this.subtitle,
//     required this.actionLabel,
//     required this.routePath,
//     required this.weightCritical,
//     this.done = false,
//   });
// }

// class MkEdition {
//   final String id;
//   final String title;
//   final String editionLabel;
//   final String tagline;
//   final String venue;
//   final String dateRange;
//   final String coverBadge;
//   final String ctaLabel;
//   final List<Color> gradient;
//   final bool isLiveOpen;

//   const MkEdition({
//     required this.id,
//     required this.title,
//     required this.editionLabel,
//     required this.tagline,
//     required this.venue,
//     required this.dateRange,
//     required this.coverBadge,
//     required this.ctaLabel,
//     required this.gradient,
//     required this.isLiveOpen,
//   });
// }

// class MkWinnerItem {
//   final String name;
//   final String title;
//   final String year;
//   final String district;
//   final String quote;
//   final String cause;
//   final List<Color> sashColors;

//   const MkWinnerItem({
//     required this.name,
//     required this.title,
//     required this.year,
//     required this.district,
//     required this.quote,
//     required this.cause,
//     required this.sashColors,
//   });
// }

// class MkScheduleItem {
//   final String id;
//   final String title;
//   final String round;
//   final String date;
//   final String time;
//   final String venue;
//   final String city;
//   final bool isLive;
//   final bool isRegistered;
//   final List<Color> accent;

//   const MkScheduleItem({
//     required this.id,
//     required this.title,
//     required this.round,
//     required this.date,
//     required this.time,
//     required this.venue,
//     required this.city,
//     required this.isLive,
//     required this.isRegistered,
//     required this.accent,
//   });
// }

// class MkSponsorItem {
//   final String name;
//   final String tier;
//   final String category;
//   final String offer;
//   final List<Color> colors;

//   const MkSponsorItem({
//     required this.name,
//     required this.tier,
//     required this.category,
//     required this.offer,
//     required this.colors,
//   });
// }

// class MkAnnouncementItem {
//   final String id;
//   final String title;
//   final String body;
//   final String date;
//   final String tag;
//   final bool isUrgent;

//   const MkAnnouncementItem({
//     required this.id,
//     required this.title,
//     required this.body,
//     required this.date,
//     required this.tag,
//     required this.isUrgent,
//   });
// }

// // ═════════════════════════════════════════════════════════════════════════════
// // MOCK REPOSITORY (Rich Miss Karnataka Domain Data)
// // ═════════════════════════════════════════════════════════════════════════════
// class MkMockData {
//   static const List<MkEdition> editions = [
//     MkEdition(
//       id: 'mk-2026',
//       title: 'Miss Karnataka 2026',
//       editionLabel: 'Season 12 · 2026',
//       tagline: 'The Crown Awaits · Auditions Open Across 6 Districts',
//       venue: 'Palace Grounds, Bengaluru',
//       dateRange: 'Aug 14 – Nov 22, 2026',
//       coverBadge: 'LIVE REGISTRATION',
//       ctaLabel: 'Continue Application',
//       gradient: [
//         Color(0xFF7584FF),
//         Color(0xFF8A6BFF),
//         Color(0xFFB56BFF),
//       ],
//       isLiveOpen: true,
//     ),
//     MkEdition(
//       id: 'mk-2025',
//       title: 'Miss Karnataka 2025',
//       editionLabel: 'Season 11 · 2025 Archive',
//       tagline: 'Relive the Grand Coronation Night at Bengaluru Palace',
//       venue: 'Bengaluru Palace Grounds',
//       dateRange: 'Concluded · Nov 2025',
//       coverBadge: 'SEASON ARCHIVE',
//       ctaLabel: 'Explore 2025 Highlights',
//       gradient: [
//         Color(0xFF9B7BFF),
//         Color(0xFFD57BFF),
//         Color(0xFFFF8FB8),
//       ],
//       isLiveOpen: false,
//     ),
//   ];

//   static List<MkTaskItem> initialTasksFor(String editionId) {
//     if (editionId == 'mk-2025') {
//       return [
//         MkTaskItem(
//           id: 't1',
//           title: 'Audition Portfolio Upload',
//           subtitle: 'Passport photo, walk video & talent clip',
//           actionLabel: 'Verified',
//           routePath: '/journey/portfolio',
//           weightCritical: true,
//           done: true,
//         ),
//         MkTaskItem(
//           id: 't2',
//           title: 'Identity & Domicile Verification',
//           subtitle: 'Aadhaar + Karnataka residency proof',
//           actionLabel: 'Verified',
//           routePath: '/journey/docs',
//           weightCritical: true,
//           done: true,
//         ),
//         MkTaskItem(
//           id: 't3',
//           title: 'Entry Fee Settlement',
//           subtitle: '₹1,500 season processing fee',
//           actionLabel: 'Paid',
//           routePath: '/payments',
//           weightCritical: false,
//           done: true,
//         ),
//         MkTaskItem(
//           id: 't4',
//           title: 'Grand Finale Orientation',
//           subtitle: 'Backstage pass & choreography briefing',
//           actionLabel: 'Completed',
//           routePath: '/events/orientation',
//           weightCritical: false,
//           done: true,
//         ),
//       ];
//     }
//     return [
//       MkTaskItem(
//         id: 't1',
//         title: 'Audition Portfolio Upload',
//         subtitle: 'Walk video, 2 portraits & talent showcase',
//         actionLabel: 'Upload',
//         routePath: '/journey/portfolio',
//         weightCritical: true,
//         done: true,
//       ),
//       MkTaskItem(
//         id: 't2',
//         title: 'Registration & Domicile Documents',
//         subtitle: 'Verify Aadhaar and Karnataka residency',
//         actionLabel: 'Complete',
//         routePath: '/journey/docs',
//         weightCritical: true,
//         done: false,
//       ),
//       MkTaskItem(
//         id: 't3',
//         title: 'Audition Slot Confirmation',
//         subtitle: 'Mangaluru Zone · Sep 18, 10:30 AM',
//         actionLabel: 'Confirm',
//         routePath: '/events/audition',
//         weightCritical: true,
//         done: false,
//       ),
//       MkTaskItem(
//         id: 't4',
//         title: 'Season Entry Fee',
//         subtitle: '₹1,500 processing & grooming kit',
//         actionLabel: 'Pay Now',
//         routePath: '/payments',
//         weightCritical: false,
//         done: false,
//       ),
//     ];
//   }

//   static const List<MkWinnerItem> winners = [
//     MkWinnerItem(
//       name: 'Ananya Rao',
//       title: 'Miss Karnataka 2025',
//       year: '2025',
//       district: 'Mangaluru',
//       quote: 'Grace is quiet confidence amplified by purpose.',
//       cause: 'Coastal Girls STEM Scholarship',
//       sashColors: [Color(0xFFD9C7FF), Color(0xFF8E6BFF)],
//     ),
//     MkWinnerItem(
//       name: 'Priya Shetty',
//       title: 'Miss Karnataka 2024',
//       year: '2024',
//       district: 'Udupi',
//       quote: 'Representing Karnataka means carrying every district with pride.',
//       cause: 'Handloom Weavers Revival',
//       sashColors: [Color(0xFFC4E2FF), Color(0xFF6675FF)],
//     ),
//     MkWinnerItem(
//       name: 'Kavya Nair',
//       title: 'Miss Karnataka 2023',
//       year: '2023',
//       district: 'Mysuru',
//       quote: 'The crown is a microphone for the causes we love.',
//       cause: 'Heritage Arts Education',
//       sashColors: [Color(0xFFFFD4EC), Color(0xFFFF8FB8)],
//     ),
//   ];

//   static const List<MkScheduleItem> schedules2026 = [
//     MkScheduleItem(
//       id: 'sched-1',
//       title: 'Mangaluru Zonal Auditions',
//       round: 'Round 1 · Auditions',
//       date: 'Sep 18, 2026',
//       time: '10:30 AM – 4:00 PM',
//       venue: 'TMA Pai Convention Centre',
//       city: 'Mangaluru',
//       isLive: false,
//       isRegistered: true,
//       accent: [Color(0xFFC4E2FF), Color(0xFF6675FF)],
//     ),
//     MkScheduleItem(
//       id: 'sched-2',
//       title: 'Mysuru Heritage Ramp Walk',
//       round: 'Round 2 · Semi-Finals',
//       date: 'Oct 09, 2026',
//       time: '5:00 PM – 8:30 PM',
//       venue: 'Mysore Palace Courtyard',
//       city: 'Mysuru',
//       isLive: false,
//       isRegistered: false,
//       accent: [Color(0xFFD9C7FF), Color(0xFF8E6BFF)],
//     ),
//     MkScheduleItem(
//       id: 'sched-3',
//       title: 'Grand Coronation Finale',
//       round: 'Finale · Crowning Night',
//       date: 'Nov 22, 2026',
//       time: '6:30 PM Onwards',
//       venue: 'Palace Grounds Arena',
//       city: 'Bengaluru',
//       isLive: false,
//       isRegistered: false,
//       accent: [Color(0xFFF7E7C6), Color(0xFFFFB899)],
//     ),
//   ];

//   static const List<MkSponsorItem> sponsors = [
//     MkSponsorItem(
//       name: 'Mysore Silks',
//       tier: 'Title Partner',
//       category: 'Couture & Handloom',
//       offer: 'Custom coronation gown & ₹25k gift voucher',
//       colors: [Color(0xFFF7E7C6), Color(0xFFFFB899)],
//     ),
//     MkSponsorItem(
//       name: 'Sandalwood Aura',
//       tier: 'Grooming Partner',
//       category: 'Skincare & Styling',
//       offer: 'VIP pageant makeover suite',
//       colors: [Color(0xFFFFD4EC), Color(0xFFD57BFF)],
//     ),
//     MkSponsorItem(
//       name: 'Cauvery Jewels',
//       tier: 'Crown Partner',
//       category: 'Fine Jewellery',
//       offer: 'Handcrafted Heirloom Tiara',
//       colors: [Color(0xFFC4E2FF), Color(0xFF6675FF)],
//     ),
//     MkSponsorItem(
//       name: 'Karnataka Tourism',
//       tier: 'Hospitality Partner',
//       category: 'State Heritage',
//       offer: 'District tour & heritage stays',
//       colors: [Color(0xFFB8F2E6), Color(0xFF5BC9B8)],
//     ),
//   ];

//   static const List<MkAnnouncementItem> announcements = [
//     MkAnnouncementItem(
//       id: 'ann-1',
//       title: 'Mangaluru Audition Slot Confirmation Open',
//       body:
//           'Contestants registered under Mangaluru zone can now confirm their 10-minute ramp & Q&A slot. Please carry a printed copy of your hall ticket and ID proof.',
//       date: 'Today · 9:15 AM',
//       tag: 'AUDITIONS',
//       isUrgent: true,
//     ),
//     MkAnnouncementItem(
//       id: 'ann-2',
//       title: 'Official Couture Partner Onboarded: Mysore Silks',
//       body:
//           'All semi-finalists will receive a complimentary styling session with Mysore Silks designers in Bengaluru prior to the Semi-Final showcase.',
//       date: 'Yesterday · 4:40 PM',
//       tag: 'PARTNERS',
//       isUrgent: false,
//     ),
//     MkAnnouncementItem(
//       id: 'ann-3',
//       title: 'Grand Finale Choreography Camp Schedule',
//       body:
//           'Selected finalists will assemble at Palace Grounds on Nov 18 for a three-day choreography intensive with celebrity director Arjun K.',
//       date: 'Sep 04, 2026',
//       tag: 'FINALE',
//       isUrgent: false,
//     ),
//   ];
// }

// // ═════════════════════════════════════════════════════════════════════════════
// // MAIN HOME SCREEN
// // ═════════════════════════════════════════════════════════════════════════════
// class MkHomeScreen extends StatefulWidget {
//   const MkHomeScreen({super.key});

//   @override
//   State<MkHomeScreen> createState() => _MkHomeScreenState();
// }

// class _MkHomeScreenState extends State<MkHomeScreen> {
//   final ScrollController _scrollController = ScrollController();
//   final ValueNotifier<double> _scrollOffset = ValueNotifier(0);

//   int _editionIndex = 0;
//   int _navIndex = 0;
//   int _unreadCount = 2;
//   bool _isAuthenticated = true;
//   bool _isOffline = false;
//   bool _isRefreshing = false;

//   late List<MkTaskItem> _tasks;

//   MkEdition get _edition => MkMockData.editions[_editionIndex];

//   @override
//   void initState() {
//     super.initState();
//     _tasks = MkMockData.initialTasksFor(_edition.id);
//     _scrollController.addListener(() {
//       if (_scrollController.hasClients) {
//         _scrollOffset.value = _scrollController.offset;
//       }
//     });
//   }

//   @override
//   void dispose() {
//     _scrollController
//       ..removeListener(() {})
//       ..dispose();
//     _scrollOffset.dispose();
//     super.dispose();
//   }

//   // Dynamic application completion ratio from real checklist tasks
//   double get _applicationProgress {
//     if (_tasks.isEmpty) return 0;
//     final criticalDone = _tasks.where((t) => t.done).length;
//     return (0.25 + (criticalDone / _tasks.length) * 0.75).clamp(0.0, 1.0);
//   }

//   void _switchEdition(int index) {
//     if (index == _editionIndex) return;
//     HapticFeedback.selectionClick();
//     setState(() {
//       _editionIndex = index;
//       _tasks = MkMockData.initialTasksFor(_edition.id);
//     });
//   }

//   void _toggleTask(int index) {
//     HapticFeedback.lightImpact();
//     setState(() {
//       _tasks[index].done = !_tasks[index].done;
//     });
//   }

//   Future<void> _handleRefresh() async {
//     setState(() => _isRefreshing = true);
//     HapticFeedback.mediumImpact();
//     await Future.delayed(const Duration(milliseconds: 900));
//     if (!mounted) return;
//     setState(() {
//       _isRefreshing = false;
//       _isOffline = false;
//     });
//   }

//   void _toggleOfflineBanner() {
//     HapticFeedback.selectionClick();
//     setState(() => _isOffline = !_isOffline);
//   }

//   // ───────────────────────────────────────────────────────────────────────────
//   // BUILD
//   // ───────────────────────────────────────────────────────────────────────────
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       extendBody: true,
//       backgroundColor: MkColors.mist,
//       body: Stack(
//         children: [
//           // 1. Alive Breathing + Parallax Aurora Backdrop
//           MkAliveAurora(
//             scrollOffset: _scrollOffset,
//             accentColors: _edition.gradient,
//           ),

//           // 2. Main Scrollable Content
//           SafeArea(
//             bottom: false,
//             child: RefreshIndicator.adaptive(
//               color: MkColors.violet,
//               backgroundColor: MkColors.surface,
//               onRefresh: _handleRefresh,
//               child: CustomScrollView(
//                 controller: _scrollController,
//                 physics: const BouncingScrollPhysics(
//                   parent: AlwaysScrollableScrollPhysics(),
//                 ),
//                 slivers: [
//                   SliverToBoxAdapter(
//                     child: Center(
//                       child: ConstrainedBox(
//                         constraints: const BoxConstraints(maxWidth: 520),
//                         child: Padding(
//                           padding: const EdgeInsets.fromLTRB(20, 8, 20, 138),
//                           child: Column(
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               // Offline Banner (ContestantStatusBand offline mode)
//                               if (_isOffline) ...[
//                                 MkScrollReveal(
//                                   child: _buildOfflineBanner(),
//                                 ),
//                                 const SizedBox(height: 12),
//                               ],

//                               // 1. Masthead Header
//                               MkScrollReveal(
//                                 child: _buildHeader(),
//                               ),
//                               const SizedBox(height: 18),

//                               // 2. Edition Switcher Pills
//                               MkScrollReveal(
//                                 delay: const Duration(milliseconds: 50),
//                                 child: _buildEditionSwitcher(),
//                               ),
//                               const SizedBox(height: 14),

//                               // 3. EditionCoverHero (3D Spring Tilt + Parallax)
//                               MkScrollReveal(
//                                 delay: const Duration(milliseconds: 90),
//                                 child: MkSpringTilt(
//                                   maxTilt: 0.032,
//                                   onTap: () => _openJourneySheet(context),
//                                   child: _buildEditionHero(),
//                                 ),
//                               ),

//                               // 4. ContestantStatusBand (Overlapping Frosted Journey Card)
//                               ClipRect(
//                                 clipBehavior: Clip.none,
//                                 child: Transform.translate(
//                                   offset: const Offset(0, -26),
//                                   child: MkScrollReveal(
//                                     delay: const Duration(milliseconds: 150),
//                                     child: _buildContestantStatusBand(),
//                                   ),
//                                 ),
//                               ),

//                               // 5. Quick Organizer Pills
//                               MkScrollReveal(
//                                 delay: const Duration(milliseconds: 200),
//                                 child: _buildQuickPills(),
//                               ),
//                               const SizedBox(height: 24),

//                               // 6. Reigning Court (Previous Winners)
//                               MkScrollReveal(
//                                 delay: const Duration(milliseconds: 250),
//                                 child: _buildReigningCourtSection(),
//                               ),
//                               const SizedBox(height: 24),

//                               // 7. The Season (Live Broadcast + Schedules)
//                               MkScrollReveal(
//                                 delay: const Duration(milliseconds: 300),
//                                 child: _buildSeasonSection(),
//                               ),
//                               const SizedBox(height: 24),

//                               // 8. Partners & Sponsors
//                               MkScrollReveal(
//                                 delay: const Duration(milliseconds: 350),
//                                 child: _buildSponsorsSection(),
//                               ),

//                               // 9. Official Dispatches (Announcements)
//                               const SizedBox(height: 24),
//                               MkScrollReveal(
//                                 delay: const Duration(milliseconds: 400),
//                                 child: _buildAnnouncementsSection(),
//                               ),

//                               // 10. Footer
//                               const SizedBox(height: 28),
//                               Center(
//                                 child: Column(
//                                   children: [
//                                     Container(
//                                       width: 28,
//                                       height: 2,
//                                       decoration: BoxDecoration(
//                                         color: MkColors.muted
//                                             .withValues(alpha: 0.25),
//                                         borderRadius: BorderRadius.circular(2),
//                                       ),
//                                     ),
//                                     const SizedBox(height: 10),
//                                     Text(
//                                       'POWERED BY HTCL TECHNOLOGIES',
//                                       textAlign: TextAlign.center,
//                                       style: TextStyle(
//                                         fontSize: 9.5,
//                                         fontWeight: FontWeight.w700,
//                                         letterSpacing: 1.6,
//                                         color: MkColors.muted
//                                             .withValues(alpha: 0.65),
//                                       ),
//                                     ),
//                                   ],
//                                 ),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ],
//       ),

//       // 3. Floating Glass Bottom Navigation Bar
//       bottomNavigationBar: _buildFloatingNavBar(),
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 0: OFFLINE BANNER
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildOfflineBanner() {
//     return MkGlassCard(
//       radius: 20,
//       padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//       child: Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(7),
//             decoration: BoxDecoration(
//               color: MkColors.peach.withValues(alpha: 0.28),
//               shape: BoxShape.circle,
//             ),
//             child: const Icon(
//               Icons.wifi_off_rounded,
//               size: 15,
//               color: Color(0xFFD96B27),
//             ),
//           ),
//           const SizedBox(width: 10),
//           const Expanded(
//             child: Text(
//               'Showing cached edition data · Tap to retry sync',
//               style: TextStyle(
//                 fontSize: 12,
//                 fontWeight: FontWeight.w600,
//                 color: MkColors.ink,
//               ),
//             ),
//           ),
//           GestureDetector(
//             onTap: _handleRefresh,
//             child: const Text(
//               'Retry',
//               style: TextStyle(
//                 fontSize: 12,
//                 fontWeight: FontWeight.w700,
//                 color: MkColors.periwinkle,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 1: MASTHEAD HEADER
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildHeader() {
//     return Row(
//       crossAxisAlignment: CrossAxisAlignment.center,
//       children: [
//         Expanded(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 children: [
//                   Container(
//                     width: 7,
//                     height: 7,
//                     decoration: BoxDecoration(
//                       color: _edition.isLiveOpen
//                           ? MkColors.liveRed
//                           : MkColors.periwinkle,
//                       shape: BoxShape.circle,
//                     ),
//                   ),
//                   const SizedBox(width: 6),
//                   Text(
//                     _isAuthenticated
//                         ? 'Good Morning, Contestant'
//                         : 'Welcome to Miss Karnataka',
//                     style: TextStyle(
//                       fontSize: 12.5,
//                       fontWeight: FontWeight.w600,
//                       color: MkColors.muted.withValues(alpha: 0.92),
//                       letterSpacing: 0.2,
//                     ),
//                   ),
//                 ],
//               ),
//               const SizedBox(height: 4),
//               RichText(
//                 text: TextSpan(
//                   style: const TextStyle(
//                     fontSize: 26,
//                     fontWeight: FontWeight.w800,
//                     color: MkColors.ink,
//                     letterSpacing: -0.7,
//                     height: 1.12,
//                   ),
//                   children: [
//                     TextSpan(
//                       text: _isAuthenticated
//                           ? 'Hello, Sneha '
//                           : 'Miss Karnataka ',
//                     ),
//                     TextSpan(
//                       text: _edition.isLiveOpen ? '✨' : '2025',
//                       style: const TextStyle(
//                         fontStyle: FontStyle.italic,
//                         fontFamily: 'Georgia',
//                         fontWeight: FontWeight.w500,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(height: 5),
//               Text(
//                 _edition.tagline,
//                 maxLines: 2,
//                 overflow: TextOverflow.ellipsis,
//                 style: TextStyle(
//                   fontSize: 12.5,
//                   height: 1.35,
//                   color: MkColors.muted.withValues(alpha: 0.9),
//                 ),
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(width: 8),

//         // Quick utility buttons + bobbing mascot
//         Row(
//           children: [
//             MkGlassIconButton(
//               icon: Icons.wifi_off_rounded,
//               tooltip: 'Simulate offline',
//               onTap: _toggleOfflineBanner,
//             ),
//             const SizedBox(width: 7),
//             MkGlassIconButton(
//               icon: Icons.notifications_none_rounded,
//               badgeCount: _unreadCount,
//               onTap: () {
//                 HapticFeedback.selectionClick();
//                 setState(() => _unreadCount = 0);
//                 _openSpringSheet(context, _NotificationSheet());
//               },
//             ),
//             const SizedBox(width: 8),
//             MkBobbingMascot(
//               onTap: () {
//                 HapticFeedback.lightImpact();
//                 ScaffoldMessenger.of(context).showSnackBar(
//                   SnackBar(
//                     behavior: SnackBarBehavior.floating,
//                     backgroundColor: MkColors.ink,
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(20),
//                     ),
//                     content: const Text(
//                       'Aura says: You are 70% closer to the crown! Keep shining ✨',
//                       style:
//                           TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 2: EDITION SWITCHER PILLS
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildEditionSwitcher() {
//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       physics: const BouncingScrollPhysics(),
//       clipBehavior: Clip.none,
//       child: Row(
//         children: [
//           for (int i = 0; i < MkMockData.editions.length; i++) ...[
//             MkSpringPressable(
//               onTap: () => _switchEdition(i),
//               child: AnimatedContainer(
//                 duration: MkMotion.normal,
//                 curve: MkMotion.easeLuminous,
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 14,
//                   vertical: 9,
//                 ),
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(22),
//                   gradient: _editionIndex == i
//                       ? LinearGradient(
//                           begin: Alignment.topLeft,
//                           end: Alignment.bottomRight,
//                           colors: [
//                             MkColors.ink,
//                             const Color(0xFF2B2A4A),
//                           ],
//                         )
//                       : LinearGradient(
//                           colors: [
//                             Colors.white.withValues(alpha: 0.82),
//                             Colors.white.withValues(alpha: 0.55),
//                           ],
//                         ),
//                   border: Border.all(
//                     color: _editionIndex == i
//                         ? Colors.white.withValues(alpha: 0.25)
//                         : Colors.white.withValues(alpha: 0.9),
//                   ),
//                   boxShadow: _editionIndex == i
//                       ? [
//                           BoxShadow(
//                             color: MkColors.violet.withValues(alpha: 0.32),
//                             blurRadius: 16,
//                             offset: const Offset(0, 6),
//                           ),
//                         ]
//                       : null,
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Icon(
//                       _editionIndex == i
//                           ? Icons.workspace_premium_rounded
//                           : Icons.history_edu_rounded,
//                       size: 15,
//                       color: _editionIndex == i
//                           ? MkColors.champagne
//                           : MkColors.muted,
//                     ),
//                     const SizedBox(width: 7),
//                     Text(
//                       MkMockData.editions[i].title,
//                       style: TextStyle(
//                         fontSize: 12.5,
//                         fontWeight: FontWeight.w700,
//                         color: _editionIndex == i ? Colors.white : MkColors.ink,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//             const SizedBox(width: 10),
//           ],
//         ],
//       ),
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 3: EDITION COVER HERO
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildEditionHero() {
//     return AnimatedContainer(
//       duration: MkMotion.page,
//       curve: MkMotion.easeLuminous,
//       width: double.infinity,
//       padding: const EdgeInsets.all(22),
//       decoration: BoxDecoration(
//         borderRadius: BorderRadius.circular(30),
//         gradient: LinearGradient(
//           begin: Alignment.topLeft,
//           end: Alignment.bottomRight,
//           colors: _edition.gradient,
//         ),
//         boxShadow: [
//           BoxShadow(
//             color: _edition.gradient.last.withValues(alpha: 0.38),
//             blurRadius: 32,
//             offset: const Offset(0, 16),
//           ),
//         ],
//       ),
//       child: Stack(
//         children: [
//           // Decorative Crown & Mountain Silhouette Vector
//           Positioned(
//             right: -12,
//             bottom: -10,
//             child: CustomPaint(
//               size: const Size(170, 120),
//               painter: _MkCrownMountainPainter(),
//             ),
//           ),

//           Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Row(
//                 children: [
//                   Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 10,
//                       vertical: 5,
//                     ),
//                     decoration: BoxDecoration(
//                       color: Colors.white.withValues(alpha: 0.22),
//                       borderRadius: BorderRadius.circular(20),
//                       border: Border.all(
//                         color: Colors.white.withValues(alpha: 0.38),
//                       ),
//                     ),
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Icon(
//                           _edition.isLiveOpen
//                               ? Icons.auto_awesome_rounded
//                               : Icons.verified_rounded,
//                           size: 13,
//                           color: Colors.white,
//                         ),
//                         const SizedBox(width: 6),
//                         Text(
//                           _edition.coverBadge,
//                           style: const TextStyle(
//                             fontSize: 10.5,
//                             fontWeight: FontWeight.w700,
//                             color: Colors.white,
//                             letterSpacing: 0.6,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   const Spacer(),
//                   Text(
//                     _edition.editionLabel,
//                     style: TextStyle(
//                       fontSize: 11.5,
//                       fontWeight: FontWeight.w600,
//                       color: Colors.white.withValues(alpha: 0.85),
//                     ),
//                   ),
//                 ],
//               ),

//               const SizedBox(height: 18),

//               Text(
//                 _edition.title,
//                 style: const TextStyle(
//                   fontSize: 25,
//                   fontWeight: FontWeight.w800,
//                   color: Colors.white,
//                   letterSpacing: -0.6,
//                 ),
//               ),
//               const SizedBox(height: 4),
//               Row(
//                 children: [
//                   const Icon(
//                     Icons.location_on_outlined,
//                     size: 14,
//                     color: Colors.white70,
//                   ),
//                   const SizedBox(width: 4),
//                   Expanded(
//                     child: Text(
//                       '${_edition.venue}  ·  ${_edition.dateRange}',
//                       style: TextStyle(
//                         fontSize: 12,
//                         color: Colors.white.withValues(alpha: 0.88),
//                         fontWeight: FontWeight.w500,
//                       ),
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                   ),
//                 ],
//               ),

//               const SizedBox(height: 18),

//               // CTA row inside hero
//               Row(
//                 children: [
//                   MkSpringPressable(
//                     onTap: () => _openJourneySheet(context),
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 16,
//                         vertical: 11,
//                       ),
//                       decoration: BoxDecoration(
//                         color: Colors.white.withValues(alpha: 0.95),
//                         borderRadius: BorderRadius.circular(24),
//                         boxShadow: [
//                           BoxShadow(
//                             color: Colors.black.withValues(alpha: 0.12),
//                             blurRadius: 12,
//                             offset: const Offset(0, 4),
//                           ),
//                         ],
//                       ),
//                       child: Row(
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           Text(
//                             _edition.ctaLabel,
//                             style: const TextStyle(
//                               fontSize: 12.5,
//                               fontWeight: FontWeight.w700,
//                               color: MkColors.ink,
//                             ),
//                           ),
//                           const SizedBox(width: 6),
//                           const Icon(
//                             Icons.arrow_forward_rounded,
//                             size: 15,
//                             color: MkColors.ink,
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                   const Spacer(),
//                   MkSpringPressable(
//                     onTap: () => _openEditionPickerSheet(context),
//                     child: Container(
//                       width: 38,
//                       height: 38,
//                       decoration: BoxDecoration(
//                         color: Colors.white.withValues(alpha: 0.22),
//                         shape: BoxShape.circle,
//                         border: Border.all(
//                           color: Colors.white.withValues(alpha: 0.4),
//                         ),
//                       ),
//                       child: const Icon(
//                         Icons.swap_horiz_rounded,
//                         color: Colors.white,
//                         size: 20,
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 4: CONTESTANT STATUS BAND (Overlapping Frosted Journey Card)
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildContestantStatusBand() {
//     final percent = (_applicationProgress * 100).round();
//     final nextTask = _tasks.firstWhere(
//       (t) => !t.done,
//       orElse: () => _tasks.first,
//     );

//     return MkGlassCard(
//       radius: 28,
//       padding: const EdgeInsets.all(18),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // Top row: status pill + percentage
//           Row(
//             children: [
//               Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
//                 decoration: BoxDecoration(
//                   color: MkColors.periwinkle.withValues(alpha: 0.14),
//                   borderRadius: BorderRadius.circular(16),
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     const Icon(
//                       Icons.track_changes_rounded,
//                       size: 14,
//                       color: MkColors.periwinkle,
//                     ),
//                     const SizedBox(width: 6),
//                     Text(
//                       _edition.isLiveOpen
//                           ? 'Contestant Journey'
//                           : '2025 Season Archive',
//                       style: const TextStyle(
//                         fontSize: 11.5,
//                         fontWeight: FontWeight.w700,
//                         color: MkColors.periwinkle,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const Spacer(),
//               Text(
//                 '$percent% Complete',
//                 style: const TextStyle(
//                   fontSize: 13,
//                   fontWeight: FontWeight.w800,
//                   color: MkColors.ink,
//                 ),
//               ),
//             ],
//           ),

//           const SizedBox(height: 12),

//           // Editorial heading
//           RichText(
//             text: TextSpan(
//               style: const TextStyle(
//                 fontSize: 19,
//                 fontWeight: FontWeight.w800,
//                 color: MkColors.ink,
//                 letterSpacing: -0.4,
//               ),
//               children: [
//                 TextSpan(
//                   text: percent >= 100
//                       ? 'All Set for the Stage! '
//                       : 'Keep Going, Sneha! ',
//                 ),
//                 TextSpan(
//                   text: 'Auditions',
//                   style: const TextStyle(
//                     fontStyle: FontStyle.italic,
//                     fontFamily: 'Georgia',
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             nextTask.done
//                 ? 'Your dossier is verified. Prepare for the ramp walk.'
//                 : 'Next up: ${nextTask.title} · ${nextTask.subtitle}',
//             style: const TextStyle(
//               fontSize: 12.5,
//               color: MkColors.muted,
//               height: 1.35,
//             ),
//           ),

//           const SizedBox(height: 14),

//           // Glowing spring progress bar
//           MkAnimatedProgressBar(value: _applicationProgress),

//           const SizedBox(height: 16),

//           // Checklist items (interactive spring checkmarks)
//           for (int i = 0; i < _tasks.length; i++)
//             Padding(
//               padding: const EdgeInsets.only(bottom: 9),
//               child: MkSpringTilt(
//                 maxTilt: 0.015,
//                 onTap: () => _toggleTask(i),
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 12,
//                     vertical: 10,
//                   ),
//                   decoration: BoxDecoration(
//                     color: _tasks[i].done
//                         ? MkColors.periwinkle.withValues(alpha: 0.08)
//                         : Colors.white.withValues(alpha: 0.62),
//                     borderRadius: BorderRadius.circular(18),
//                     border: Border.all(
//                       color: _tasks[i].done
//                           ? MkColors.periwinkle.withValues(alpha: 0.24)
//                           : Colors.white.withValues(alpha: 0.85),
//                     ),
//                   ),
//                   child: Row(
//                     children: [
//                       MkAnimatedCheckCircle(
//                         checked: _tasks[i].done,
//                         accent: MkColors.violet,
//                       ),
//                       const SizedBox(width: 11),
//                       Expanded(
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             AnimatedDefaultTextStyle(
//                               duration: MkMotion.fast,
//                               style: TextStyle(
//                                 fontSize: 13.5,
//                                 fontWeight: FontWeight.w700,
//                                 color: _tasks[i].done
//                                     ? MkColors.muted.withValues(alpha: 0.7)
//                                     : MkColors.ink,
//                                 decoration: _tasks[i].done
//                                     ? TextDecoration.lineThrough
//                                     : TextDecoration.none,
//                                 decorationColor: MkColors.muted,
//                               ),
//                               child: Text(_tasks[i].title),
//                             ),
//                             const SizedBox(height: 2),
//                             Text(
//                               _tasks[i].subtitle,
//                               style: const TextStyle(
//                                 fontSize: 11.5,
//                                 color: MkColors.muted,
//                               ),
//                               maxLines: 1,
//                               overflow: TextOverflow.ellipsis,
//                             ),
//                           ],
//                         ),
//                       ),
//                       const SizedBox(width: 8),
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 9,
//                           vertical: 5,
//                         ),
//                         decoration: BoxDecoration(
//                           color: _tasks[i].done
//                               ? MkColors.ink.withValues(alpha: 0.08)
//                               : MkColors.ink,
//                           borderRadius: BorderRadius.circular(14),
//                         ),
//                         child: Text(
//                           _tasks[i].done ? 'Done' : _tasks[i].actionLabel,
//                           style: TextStyle(
//                             fontSize: 10.5,
//                             fontWeight: FontWeight.w700,
//                             color:
//                                 _tasks[i].done ? MkColors.muted : Colors.white,
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 5: QUICK ORGANIZER PILLS
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildQuickPills() {
//     final pills = [
//       ('Upload Portfolio', Icons.cloud_upload_outlined),
//       ('Audition Pass', Icons.confirmation_number_outlined),
//       ('Pay Entry Fee', Icons.payments_outlined),
//       ('Partner Inquiry', Icons.handshake_outlined),
//     ];

//     return SingleChildScrollView(
//       scrollDirection: Axis.horizontal,
//       physics: const BouncingScrollPhysics(),
//       clipBehavior: Clip.none,
//       child: Row(
//         children: [
//           for (final p in pills) ...[
//             MkSpringTilt(
//               maxTilt: 0.02,
//               onTap: () {
//                 HapticFeedback.selectionClick();
//                 _openSpringSheet(context, _QuickActionSheet(title: p.$1));
//               },
//               child: MkGlassCard(
//                 radius: 22,
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 14,
//                   vertical: 10,
//                 ),
//                 child: Row(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Icon(p.$2, size: 15, color: MkColors.periwinkle),
//                     const SizedBox(width: 8),
//                     Text(
//                       p.$1,
//                       style: const TextStyle(
//                         fontSize: 12.5,
//                         fontWeight: FontWeight.w700,
//                         color: MkColors.ink,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//             const SizedBox(width: 10),
//           ],
//         ],
//       ),
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 6: REIGNING COURT (Previous Winners Rail)
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildReigningCourtSection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text(
//                   'The Reigning Court',
//                   style: TextStyle(
//                     fontSize: 19,
//                     fontWeight: FontWeight.w800,
//                     color: MkColors.ink,
//                     letterSpacing: -0.4,
//                   ),
//                 ),
//                 Text(
//                   'Legacy of grace across Karnataka',
//                   style: TextStyle(
//                     fontSize: 12,
//                     color: MkColors.muted.withValues(alpha: 0.9),
//                   ),
//                 ),
//               ],
//             ),
//             MkSpringPressable(
//               onTap: () {
//                 HapticFeedback.selectionClick();
//                 _openSpringSheet(context, _CourtArchiveSheet());
//               },
//               child: const Row(
//                 children: [
//                   Text(
//                     'See All',
//                     style: TextStyle(
//                       fontSize: 12.5,
//                       fontWeight: FontWeight.w700,
//                       color: MkColors.muted,
//                     ),
//                   ),
//                   SizedBox(width: 2),
//                   Icon(
//                     Icons.chevron_right_rounded,
//                     size: 18,
//                     color: MkColors.muted,
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//         const SizedBox(height: 12),
//         SizedBox(
//           height: 152,
//           child: ListView.separated(
//             scrollDirection: Axis.horizontal,
//             physics: const BouncingScrollPhysics(),
//             clipBehavior: Clip.none,
//             itemCount: MkMockData.winners.length,
//             separatorBuilder: (_, __) => const SizedBox(width: 12),
//             itemBuilder: (context, index) {
//               final w = MkMockData.winners[index];
//               return MkSpringTilt(
//                 maxTilt: 0.025,
//                 onTap: () => _openSpringSheet(
//                   context,
//                   _WinnerDetailSheet(winner: w),
//                 ),
//                 child: MkGlassCard(
//                   radius: 24,
//                   padding: const EdgeInsets.all(15),
//                   child: SizedBox(
//                     width: 164,
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Row(
//                           children: [
//                             Container(
//                               width: 34,
//                               height: 34,
//                               decoration: BoxDecoration(
//                                 shape: BoxShape.circle,
//                                 gradient: LinearGradient(
//                                   begin: Alignment.topLeft,
//                                   end: Alignment.bottomRight,
//                                   colors: w.sashColors,
//                                 ),
//                                 boxShadow: [
//                                   BoxShadow(
//                                     color: w.sashColors.last
//                                         .withValues(alpha: 0.38),
//                                     blurRadius: 10,
//                                     offset: const Offset(0, 4),
//                                   ),
//                                 ],
//                               ),
//                               child: const Icon(
//                                 Icons.emoji_events_rounded,
//                                 size: 17,
//                                 color: Colors.white,
//                               ),
//                             ),
//                             const Spacer(),
//                             Container(
//                               padding: const EdgeInsets.symmetric(
//                                 horizontal: 7,
//                                 vertical: 3,
//                               ),
//                               decoration: BoxDecoration(
//                                 color: Colors.white.withValues(alpha: 0.75),
//                                 borderRadius: BorderRadius.circular(10),
//                               ),
//                               child: Text(
//                                 w.year,
//                                 style: const TextStyle(
//                                   fontSize: 10,
//                                   fontWeight: FontWeight.w800,
//                                   color: MkColors.ink,
//                                 ),
//                               ),
//                             ),
//                           ],
//                         ),
//                         const Spacer(),
//                         Text(
//                           w.name,
//                           style: const TextStyle(
//                             fontSize: 14,
//                             fontWeight: FontWeight.w800,
//                             color: MkColors.ink,
//                           ),
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                         const SizedBox(height: 2),
//                         Text(
//                           w.title,
//                           style: const TextStyle(
//                             fontSize: 11,
//                             fontWeight: FontWeight.w600,
//                             color: MkColors.periwinkle,
//                           ),
//                         ),
//                         const SizedBox(height: 3),
//                         Text(
//                           w.district,
//                           style: const TextStyle(
//                             fontSize: 10.5,
//                             color: MkColors.muted,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               );
//             },
//           ),
//         ),
//       ],
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 7: THE SEASON (Live Broadcast Feature + Upcoming Schedules)
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildSeasonSection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             const Text(
//               'The Season',
//               style: TextStyle(
//                 fontSize: 19,
//                 fontWeight: FontWeight.w800,
//                 color: MkColors.ink,
//                 letterSpacing: -0.4,
//               ),
//             ),
//             MkSpringPressable(
//               onTap: () => _openSpringSheet(context, Text("Hello")),
//               child: const Row(
//                 children: [
//                   Text(
//                     'Season Hub',
//                     style: TextStyle(
//                       fontSize: 12.5,
//                       fontWeight: FontWeight.w700,
//                       color: MkColors.muted,
//                     ),
//                   ),
//                   Icon(
//                     Icons.chevron_right_rounded,
//                     size: 18,
//                     color: MkColors.muted,
//                   ),
//                 ],
//               ),
//             ),
//           ],
//         ),
//         const SizedBox(height: 12),

//         // Live Broadcast Feature Card
//         MkSpringTilt(
//           maxTilt: 0.028,
//           onTap: () => _openSpringSheet(
//             context,
//             _BroadcastLiveSheet(edition: _edition),
//           ),
//           child: Container(
//             padding: const EdgeInsets.all(18),
//             decoration: BoxDecoration(
//               borderRadius: BorderRadius.circular(26),
//               gradient: const LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [
//                   Color(0xFF1B1B2A),
//                   Color(0xFF2E294E),
//                   Color(0xFF4A357A),
//                 ],
//               ),
//               boxShadow: [
//                 BoxShadow(
//                   color: MkColors.ink.withValues(alpha: 0.28),
//                   blurRadius: 26,
//                   offset: const Offset(0, 12),
//                 ),
//               ],
//             ),
//             child: Row(
//               children: [
//                 Container(
//                   width: 46,
//                   height: 46,
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     gradient: const LinearGradient(
//                       colors: [MkColors.liveRed, Color(0xFFFF8FA8)],
//                     ),
//                     boxShadow: [
//                       BoxShadow(
//                         color: MkColors.liveRed.withValues(alpha: 0.45),
//                         blurRadius: 14,
//                       ),
//                     ],
//                   ),
//                   child: const Icon(
//                     Icons.sensors_rounded,
//                     color: Colors.white,
//                     size: 22,
//                   ),
//                 ),
//                 const SizedBox(width: 14),
//                 Expanded(
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Row(
//                         children: [
//                           Container(
//                             padding: const EdgeInsets.symmetric(
//                               horizontal: 7,
//                               vertical: 2,
//                             ),
//                             decoration: BoxDecoration(
//                               color: MkColors.liveRed,
//                               borderRadius: BorderRadius.circular(8),
//                             ),
//                             child: const Text(
//                               'LIVE STAGE',
//                               style: TextStyle(
//                                 fontSize: 9.5,
//                                 fontWeight: FontWeight.w800,
//                                 color: Colors.white,
//                                 letterSpacing: 0.5,
//                               ),
//                             ),
//                           ),
//                           const SizedBox(width: 8),
//                           Text(
//                             _edition.isLiveOpen
//                                 ? 'Auditions Heat 1'
//                                 : 'Coronation Replay',
//                             style: const TextStyle(
//                               fontSize: 11.5,
//                               fontWeight: FontWeight.w600,
//                               color: Colors.white70,
//                             ),
//                           ),
//                         ],
//                       ),
//                       const SizedBox(height: 5),
//                       const Text(
//                         'Watch Backstage & Ramp Showcase',
//                         style: TextStyle(
//                           fontSize: 14.5,
//                           fontWeight: FontWeight.w800,
//                           color: Colors.white,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//                 Container(
//                   width: 34,
//                   height: 34,
//                   decoration: BoxDecoration(
//                     color: Colors.white.withValues(alpha: 0.16),
//                     shape: BoxShape.circle,
//                   ),
//                   child: const Icon(
//                     Icons.play_arrow_rounded,
//                     color: Colors.white,
//                     size: 20,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//         ),

//         const SizedBox(height: 14),

//         // Upcoming Schedules Glass Cards
//         for (final s in MkMockData.schedules2026)
//           Padding(
//             padding: const EdgeInsets.only(bottom: 11),
//             child: MkSpringTilt(
//               maxTilt: 0.02,
//               onTap: () => _openSpringSheet(
//                 context,
//                 _ScheduleDetailSheet(schedule: s),
//               ),
//               child: MkGlassCard(
//                 radius: 24,
//                 padding: const EdgeInsets.all(14),
//                 child: Row(
//                   children: [
//                     Container(
//                       width: 44,
//                       height: 44,
//                       decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(16),
//                         gradient: LinearGradient(
//                           begin: Alignment.topLeft,
//                           end: Alignment.bottomRight,
//                           colors: s.accent,
//                         ),
//                       ),
//                       child: const Icon(
//                         Icons.event_available_rounded,
//                         color: Colors.white,
//                         size: 20,
//                       ),
//                     ),
//                     const SizedBox(width: 13),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             s.round,
//                             style: const TextStyle(
//                               fontSize: 10.5,
//                               fontWeight: FontWeight.w700,
//                               color: MkColors.periwinkle,
//                               letterSpacing: 0.3,
//                             ),
//                           ),
//                           const SizedBox(height: 2),
//                           Text(
//                             s.title,
//                             style: const TextStyle(
//                               fontSize: 14,
//                               fontWeight: FontWeight.w800,
//                               color: MkColors.ink,
//                             ),
//                           ),
//                           const SizedBox(height: 2),
//                           Text(
//                             '${s.date} · ${s.time} · ${s.city}',
//                             style: const TextStyle(
//                               fontSize: 11.5,
//                               color: MkColors.muted,
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                     if (s.isRegistered)
//                       Container(
//                         padding: const EdgeInsets.symmetric(
//                           horizontal: 8,
//                           vertical: 4,
//                         ),
//                         decoration: BoxDecoration(
//                           color: MkColors.periwinkle.withValues(alpha: 0.14),
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: const Text(
//                           'Slot Booked',
//                           style: TextStyle(
//                             fontSize: 10,
//                             fontWeight: FontWeight.w700,
//                             color: MkColors.periwinkle,
//                           ),
//                         ),
//                       ),
//                     const SizedBox(width: 4),
//                     const Icon(
//                       Icons.chevron_right_rounded,
//                       color: MkColors.muted,
//                       size: 20,
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//       ],
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 8: PARTNERS & SPONSORS
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildSponsorsSection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text(
//                   'Partners & Sponsors',
//                   style: TextStyle(
//                     fontSize: 19,
//                     fontWeight: FontWeight.w800,
//                     color: MkColors.ink,
//                     letterSpacing: -0.4,
//                   ),
//                 ),
//                 Text(
//                   'Official Season Collaborators',
//                   style: TextStyle(
//                     fontSize: 12,
//                     color: MkColors.muted.withValues(alpha: 0.9),
//                   ),
//                 ),
//               ],
//             ),
//             MkSpringPressable(
//               onTap: () => _openSpringSheet(
//                 context,
//                 _InquirySheet(edition: _edition),
//               ),
//               child: Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
//                 decoration: BoxDecoration(
//                   color: MkColors.ink,
//                   borderRadius: BorderRadius.circular(18),
//                 ),
//                 child: const Text(
//                   'Partner Inquiry',
//                   style: TextStyle(
//                     fontSize: 11,
//                     fontWeight: FontWeight.w700,
//                     color: Colors.white,
//                   ),
//                 ),
//               ),
//             ),
//           ],
//         ),
//         const SizedBox(height: 12),
//         SizedBox(
//           height: 112,
//           child: ListView.separated(
//             scrollDirection: Axis.horizontal,
//             physics: const BouncingScrollPhysics(),
//             clipBehavior: Clip.none,
//             itemCount: MkMockData.sponsors.length,
//             separatorBuilder: (_, __) => const SizedBox(width: 11),
//             itemBuilder: (context, index) {
//               final sp = MkMockData.sponsors[index];
//               return MkSpringTilt(
//                 maxTilt: 0.025,
//                 onTap: () => _openSpringSheet(
//                   context,
//                   _SponsorDetailSheet(sponsor: sp, edition: _edition),
//                 ),
//                 child: MkGlassCard(
//                   radius: 22,
//                   padding: const EdgeInsets.all(13),
//                   child: SizedBox(
//                     width: 144,
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Container(
//                           width: 30,
//                           height: 30,
//                           decoration: BoxDecoration(
//                             shape: BoxShape.circle,
//                             gradient: LinearGradient(colors: sp.colors),
//                           ),
//                           child: const Icon(
//                             Icons.diamond_outlined,
//                             size: 15,
//                             color: Colors.white,
//                           ),
//                         ),
//                         const SizedBox(height: 8),
//                         Text(
//                           sp.name,
//                           style: const TextStyle(
//                             fontSize: 13.5,
//                             fontWeight: FontWeight.w800,
//                             color: MkColors.ink,
//                           ),
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                         Text(
//                           sp.tier,
//                           style: const TextStyle(
//                             fontSize: 10.5,
//                             fontWeight: FontWeight.w600,
//                             color: MkColors.periwinkle,
//                           ),
//                           maxLines: 1,
//                           overflow: TextOverflow.ellipsis,
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               );
//             },
//           ),
//         ),
//       ],
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SECTION 9: OFFICIAL DISPATCHES (Announcements)
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildAnnouncementsSection() {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const Text(
//           'Official Dispatches',
//           style: TextStyle(
//             fontSize: 19,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//             letterSpacing: -0.4,
//           ),
//         ),
//         const SizedBox(height: 12),
//         for (final a in MkMockData.announcements)
//           Padding(
//             padding: const EdgeInsets.only(bottom: 11),
//             child: MkSpringTilt(
//               maxTilt: 0.02,
//               onTap: () => _openSpringSheet(
//                 context,
//                 _AnnouncementSheet(item: a),
//               ),
//               child: MkGlassCard(
//                 radius: 22,
//                 padding: const EdgeInsets.all(14),
//                 child: Row(
//                   children: [
//                     Container(
//                       width: 36,
//                       height: 36,
//                       decoration: BoxDecoration(
//                         shape: BoxShape.circle,
//                         color: a.isUrgent
//                             ? MkColors.liveRed.withValues(alpha: 0.14)
//                             : MkColors.violet.withValues(alpha: 0.12),
//                       ),
//                       child: Icon(
//                         a.isUrgent
//                             ? Icons.campaign_rounded
//                             : Icons.article_outlined,
//                         size: 18,
//                         color: a.isUrgent ? MkColors.liveRed : MkColors.violet,
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Row(
//                             children: [
//                               Container(
//                                 padding: const EdgeInsets.symmetric(
//                                   horizontal: 6,
//                                   vertical: 2,
//                                 ),
//                                 decoration: BoxDecoration(
//                                   color: MkColors.periwinkle
//                                       .withValues(alpha: 0.13),
//                                   borderRadius: BorderRadius.circular(6),
//                                 ),
//                                 child: Text(
//                                   a.tag,
//                                   style: const TextStyle(
//                                     fontSize: 9.5,
//                                     fontWeight: FontWeight.w800,
//                                     color: MkColors.periwinkle,
//                                   ),
//                                 ),
//                               ),
//                               const SizedBox(width: 6),
//                               Text(
//                                 a.date,
//                                 style: const TextStyle(
//                                   fontSize: 10.5,
//                                   color: MkColors.muted,
//                                 ),
//                               ),
//                             ],
//                           ),
//                           const SizedBox(height: 4),
//                           Text(
//                             a.title,
//                             style: const TextStyle(
//                               fontSize: 13.5,
//                               fontWeight: FontWeight.w700,
//                               color: MkColors.ink,
//                             ),
//                             maxLines: 1,
//                             overflow: TextOverflow.ellipsis,
//                           ),
//                         ],
//                       ),
//                     ),
//                     const Icon(
//                       Icons.chevron_right_rounded,
//                       color: MkColors.muted,
//                       size: 20,
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//       ],
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // FLOATING GLASS NAVIGATION BAR
//   // ═══════════════════════════════════════════════════════════════════════════
//   Widget _buildFloatingNavBar() {
//     final items = [
//       (Icons.home_rounded, 'Home'),
//       (Icons.event_rounded, 'Season'),
//       (Icons.auto_stories_rounded, 'Journey'),
//       (Icons.person_outline_rounded, 'Profile'),
//     ];

//     return SafeArea(
//       top: false,
//       child: Padding(
//         padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
//         child: Center(
//           child: ConstrainedBox(
//             constraints: const BoxConstraints(maxWidth: 460),
//             child: ClipRRect(
//               borderRadius: BorderRadius.circular(34),
//               child: BackdropFilter(
//                 filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
//                 child: Container(
//                   height: 68,
//                   padding: const EdgeInsets.symmetric(horizontal: 10),
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(34),
//                     gradient: LinearGradient(
//                       colors: [
//                         Colors.white.withValues(alpha: 0.88),
//                         Colors.white.withValues(alpha: 0.64),
//                       ],
//                     ),
//                     border: Border.all(
//                       color: Colors.white.withValues(alpha: 0.92),
//                       width: 1.4,
//                     ),
//                     boxShadow: [
//                       BoxShadow(
//                         color: MkColors.periwinkle.withValues(alpha: 0.18),
//                         blurRadius: 30,
//                         offset: const Offset(0, 10),
//                       ),
//                     ],
//                   ),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceAround,
//                     children: [
//                       _buildNavItem(0, items[0].$1, items[0].$2),
//                       _buildNavItem(1, items[1].$1, items[1].$2),

//                       // Center glowing + quick action orb
//                       MkSpringPressable(
//                         onTap: () => _openSpringSheet(
//                           context,
//                           const _QuickActionSheet(title: 'Quick Action'),
//                         ),
//                         child: Container(
//                           width: 50,
//                           height: 50,
//                           decoration: BoxDecoration(
//                             shape: BoxShape.circle,
//                             gradient: const LinearGradient(
//                               begin: Alignment.topLeft,
//                               end: Alignment.bottomRight,
//                               colors: [
//                                 Color(0xFF7988FF),
//                                 Color(0xFF9E6BFF),
//                               ],
//                             ),
//                             boxShadow: [
//                               BoxShadow(
//                                 color: MkColors.violet.withValues(alpha: 0.45),
//                                 blurRadius: 18,
//                                 offset: const Offset(0, 8),
//                               ),
//                             ],
//                           ),
//                           child: const Icon(
//                             Icons.add_rounded,
//                             color: Colors.white,
//                             size: 28,
//                           ),
//                         ),
//                       ),

//                       _buildNavItem(2, items[2].$1, items[2].$2),
//                       _buildNavItem(3, items[3].$1, items[3].$2),
//                     ],
//                   ),
//                 ),
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _buildNavItem(int index, IconData icon, String label) {
//     final selected = _navIndex == index;
//     return GestureDetector(
//       behavior: HitTestBehavior.opaque,
//       onTap: () {
//         setState(() => _navIndex = index);
//         HapticFeedback.selectionClick();
//       },
//       child: AnimatedContainer(
//         duration: const Duration(milliseconds: 260),
//         curve: Curves.easeOutCubic,
//         padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
//         decoration: BoxDecoration(
//           color: selected
//               ? MkColors.periwinkle.withValues(alpha: 0.12)
//               : Colors.transparent,
//           borderRadius: BorderRadius.circular(18),
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(
//               icon,
//               size: 22,
//               color: selected ? MkColors.periwinkle : MkColors.muted,
//             ),
//             const SizedBox(height: 2),
//             Text(
//               label,
//               style: TextStyle(
//                 fontSize: 10,
//                 fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
//                 color: selected ? MkColors.periwinkle : MkColors.muted,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   // ═══════════════════════════════════════════════════════════════════════════
//   // SPRING BOTTOM SHEET LAUNCHER
//   // ═══════════════════════════════════════════════════════════════════════════
//   void _openSpringSheet(BuildContext context, Widget sheetContent) {
//     HapticFeedback.mediumImpact();
//     showModalBottomSheet(
//       context: context,
//       useRootNavigator: true,
//       isScrollControlled: true,
//       backgroundColor: Colors.transparent,
//       barrierColor: MkColors.scrim.withValues(alpha: 0.32),
//       builder: (_) => MkSpringSheetShell(child: sheetContent),
//     );
//   }

//   void _openJourneySheet(BuildContext context) {
//     _openSpringSheet(
//         context,
//         _JourneyOverviewSheet(
//             edition: _edition, progress: _applicationProgress));
//   }

//   void _openEditionPickerSheet(BuildContext context) {
//     _openSpringSheet(
//       context,
//       _EditionPickerSheet(
//         selectedIndex: _editionIndex,
//         onSelected: (i) {
//           Navigator.pop(context);
//           _switchEdition(i);
//         },
//       ),
//     );
//   }
// }

// // ═════════════════════════════════════════════════════════════════════════════
// // MOTION & UI SYSTEM COMPONENTS
// // ═════════════════════════════════════════════════════════════════════════════

// // 1. Alive Breathing + Parallax Aurora Background
// class MkAliveAurora extends StatefulWidget {
//   final ValueNotifier<double> scrollOffset;
//   final List<Color> accentColors;

//   const MkAliveAurora({
//     super.key,
//     required this.scrollOffset,
//     this.accentColors = const [MkColors.lavender, MkColors.sky, MkColors.blush],
//   });

//   @override
//   State<MkAliveAurora> createState() => _MkAliveAuroraState();
// }

// class _MkAliveAuroraState extends State<MkAliveAurora>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _controller;

//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 12),
//     )..repeat();
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//     if (MediaQuery.disableAnimationsOf(context)) {
//       _controller.stop();
//       _controller.value = 0.35;
//     } else if (!_controller.isAnimating) {
//       _controller.repeat();
//     }
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return RepaintBoundary(
//       child: AnimatedBuilder(
//         animation: Listenable.merge([_controller, widget.scrollOffset]),
//         builder: (context, _) {
//           final t = _controller.value * 2 * math.pi;
//           final s = widget.scrollOffset.value;

//           return IgnorePointer(
//             child: Stack(
//               children: [
//                 // Base luminous canvas
//                 Container(
//                   decoration: const BoxDecoration(
//                     gradient: LinearGradient(
//                       begin: Alignment.topLeft,
//                       end: Alignment.bottomRight,
//                       colors: [
//                         Color(0xFFF7F9FF),
//                         Color(0xFFF1F3FC),
//                         Color(0xFFF8F2FC),
//                       ],
//                     ),
//                   ),
//                 ),

//                 // Blob 1: Sky top-left (slow parallax)
//                 Positioned(
//                   top: -90 - s * 0.08 + math.sin(t) * 18,
//                   left: -70 + math.cos(t * 0.8) * 16,
//                   child: MkGlowBlob(
//                     color: MkColors.sky.withValues(alpha: 0.78),
//                     size: 310,
//                     blur: 65,
//                   ),
//                 ),

//                 // Blob 2: Lavender top-right (medium parallax)
//                 Positioned(
//                   top: 20 + s * 0.12 + math.cos(t * 0.9) * 20,
//                   right: -90 + math.sin(t * 0.7) * 14,
//                   child: MkGlowBlob(
//                     color: MkColors.lavender.withValues(alpha: 0.82),
//                     size: 330,
//                     blur: 70,
//                   ),
//                 ),

//                 // Blob 3: Blush mid-left (faster parallax)
//                 Positioned(
//                   top: 380 - s * 0.18 + math.sin(t * 1.1) * 16,
//                   left: -80,
//                   child: MkGlowBlob(
//                     color: MkColors.blush.withValues(alpha: 0.68),
//                     size: 280,
//                     blur: 65,
//                   ),
//                 ),

//                 // Blob 4: Champagne/Violet bottom-right
//                 Positioned(
//                   bottom: 20 - s * 0.10 + math.cos(t * 0.75) * 18,
//                   right: -60,
//                   child: MkGlowBlob(
//                     color: MkColors.champagne.withValues(alpha: 0.55),
//                     size: 320,
//                     blur: 68,
//                   ),
//                 ),
//               ],
//             ),
//           );
//         },
//       ),
//     );
//   }
// }

// class MkGlowBlob extends StatelessWidget {
//   final Color color;
//   final double size;
//   final double blur;

//   const MkGlowBlob({
//     required this.color,
//     required this.size,
//     required this.blur,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return ImageFiltered(
//       imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
//       child: Container(
//         width: size,
//         height: size,
//         decoration: BoxDecoration(
//           shape: BoxShape.circle,
//           color: color,
//         ),
//       ),
//     );
//   }
// }

// // 2. Frosted Glass Card
// class MkGlassCard extends StatelessWidget {
//   final Widget child;
//   final EdgeInsetsGeometry padding;
//   final double radius;

//   const MkGlassCard({
//     super.key,
//     required this.child,
//     this.padding = const EdgeInsets.all(16),
//     this.radius = 26,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return ClipRRect(
//       borderRadius: BorderRadius.circular(radius),
//       child: BackdropFilter(
//         filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
//         child: Container(
//           padding: padding,
//           decoration: BoxDecoration(
//             borderRadius: BorderRadius.circular(radius),
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [
//                 Colors.white.withValues(alpha: 0.84),
//                 Colors.white.withValues(alpha: 0.48),
//               ],
//             ),
//             border: Border.all(
//               color: Colors.white.withValues(alpha: 0.90),
//               width: 1.25,
//             ),
//             boxShadow: [
//               BoxShadow(
//                 color: MkColors.periwinkle.withValues(alpha: 0.09),
//                 blurRadius: 22,
//                 offset: const Offset(0, 10),
//               ),
//             ],
//           ),
//           child: child,
//         ),
//       ),
//     );
//   }
// }

// // 3. 3D Spring Tilt Card
// class MkSpringTilt extends StatefulWidget {
//   final Widget child;
//   final VoidCallback? onTap;
//   final double maxTilt;

//   const MkSpringTilt({
//     super.key,
//     required this.child,
//     this.onTap,
//     this.maxTilt = 0.035,
//   });

//   @override
//   State<MkSpringTilt> createState() => _MkSpringTiltState();
// }

// class _MkSpringTiltState extends State<MkSpringTilt> {
//   Offset _tilt = Offset.zero;
//   bool _pressed = false;

//   void _updateTilt(Offset localPos, Size size) {
//     final center = size.center(Offset.zero);
//     final dx = ((localPos.dx - center.dx) / (size.width / 2)).clamp(-1.0, 1.0);
//     final dy = ((localPos.dy - center.dy) / (size.height / 2)).clamp(-1.0, 1.0);
//     setState(() => _tilt = Offset(dx, dy));
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (MediaQuery.disableAnimationsOf(context)) {
//       return GestureDetector(onTap: widget.onTap, child: widget.child);
//     }

//     final scale = _pressed ? 0.97 : 1.0;

//     return LayoutBuilder(
//       builder: (context, constraints) {
//         final size = Size(constraints.maxWidth, constraints.maxHeight);
//         return GestureDetector(
//           behavior: HitTestBehavior.opaque,
//           onTapDown: (d) {
//             setState(() => _pressed = true);
//             _updateTilt(d.localPosition, size);
//           },
//           onTapUp: (_) {
//             setState(() {
//               _pressed = false;
//               _tilt = Offset.zero;
//             });
//             widget.onTap?.call();
//           },
//           onTapCancel: () {
//             setState(() {
//               _pressed = false;
//               _tilt = Offset.zero;
//             });
//           },
//           onPanUpdate: (d) => _updateTilt(d.localPosition, size),
//           onPanEnd: (_) => setState(() => _tilt = Offset.zero),
//           child: TweenAnimationBuilder<Offset>(
//             tween: Tween(end: _tilt),
//             duration: MkMotion.fast,
//             curve: MkMotion.easeSoft,
//             builder: (context, smooth, child) {
//               final sx = smooth.dy * widget.maxTilt;
//               final sy = -smooth.dx * widget.maxTilt;
//               final m = Matrix4.identity()
//                 ..setEntry(3, 2, 0.0014)
//                 ..rotateX(sx)
//                 ..rotateY(sy)
//                 ..scale(scale);
//               return Transform(
//                 alignment: Alignment.center,
//                 transform: m,
//                 child: child,
//               );
//             },
//             child: widget.child,
//           ),
//         );
//       },
//     );
//   }
// }

// // 4. Viewport Scroll Reveal
// class MkScrollReveal extends StatefulWidget {
//   final Widget child;
//   final Duration delay;

//   const MkScrollReveal({
//     super.key,
//     required this.child,
//     this.delay = Duration.zero,
//   });

//   @override
//   State<MkScrollReveal> createState() => _MkScrollRevealState();
// }

// class _MkScrollRevealState extends State<MkScrollReveal> {
//   bool _visible = false;

//   @override
//   void initState() {
//     super.initState();
//     Future.delayed(const Duration(milliseconds: 60), () {
//       if (mounted) setState(() => _visible = true);
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     if (MediaQuery.disableAnimationsOf(context)) return widget.child;
//     return AnimatedOpacity(
//       opacity: _visible ? 1 : 0,
//       duration: MkMotion.page + widget.delay,
//       curve: MkMotion.easeLuminous,
//       child: AnimatedSlide(
//         offset: _visible ? Offset.zero : const Offset(0, 0.07),
//         duration: MkMotion.page + widget.delay,
//         curve: MkMotion.easeLuminous,
//         child: widget.child,
//       ),
//     );
//   }
// }

// // 5. Spring Pressable
// class MkSpringPressable extends StatefulWidget {
//   final Widget child;
//   final VoidCallback onTap;

//   const MkSpringPressable(
//       {super.key, required this.child, required this.onTap});

//   @override
//   State<MkSpringPressable> createState() => _MkSpringPressableState();
// }

// class _MkSpringPressableState extends State<MkSpringPressable> {
//   bool _pressed = false;

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTapDown: (_) => setState(() => _pressed = true),
//       onTapUp: (_) {
//         setState(() => _pressed = false);
//         widget.onTap();
//       },
//       onTapCancel: () => setState(() => _pressed = false),
//       child: AnimatedScale(
//         scale: _pressed ? 0.93 : 1.0,
//         duration: const Duration(milliseconds: 120),
//         curve: Curves.easeOut,
//         child: widget.child,
//       ),
//     );
//   }
// }

// // 6. Animated Check Circle
// class MkAnimatedCheckCircle extends StatelessWidget {
//   final bool checked;
//   final Color accent;

//   const MkAnimatedCheckCircle({
//     super.key,
//     required this.checked,
//     required this.accent,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return TweenAnimationBuilder<double>(
//       tween: Tween(end: checked ? 1.0 : 0.0),
//       duration: const Duration(milliseconds: 320),
//       curve: MkMotion.easeSpring,
//       builder: (context, v, _) {
//         return Container(
//           width: 26,
//           height: 26,
//           decoration: BoxDecoration(
//             shape: BoxShape.circle,
//             gradient: LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: checked
//                   ? [MkColors.periwinkle, MkColors.violet]
//                   : [
//                       Colors.white.withValues(alpha: 0.75),
//                       Colors.white.withValues(alpha: 0.45),
//                     ],
//             ),
//             border: Border.all(
//               color: checked
//                   ? Colors.transparent
//                   : MkColors.muted.withValues(alpha: 0.35),
//               width: 1.5,
//             ),
//             boxShadow: checked
//                 ? [
//                     BoxShadow(
//                       color: accent.withValues(alpha: 0.42),
//                       blurRadius: 12,
//                       offset: const Offset(0, 4),
//                     ),
//                   ]
//                 : null,
//           ),
//           child: Transform.scale(
//             scale: v.clamp(0.0, 1.2),
//             child: const Icon(
//               Icons.check_rounded,
//               size: 16,
//               color: Colors.white,
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// // 7. Glow Progress Bar
// class MkAnimatedProgressBar extends StatelessWidget {
//   final double value;

//   const MkAnimatedProgressBar({super.key, required this.value});

//   @override
//   Widget build(BuildContext context) {
//     return TweenAnimationBuilder<double>(
//       tween: Tween(end: value),
//       duration: const Duration(milliseconds: 680),
//       curve: Curves.easeOutQuart,
//       builder: (context, v, _) {
//         return Container(
//           height: 12,
//           decoration: BoxDecoration(
//             color: MkColors.ink.withValues(alpha: 0.07),
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: Align(
//             alignment: Alignment.centerLeft,
//             child: FractionallySizedBox(
//               widthFactor: v.clamp(0.06, 1.0),
//               child: Container(
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(12),
//                   gradient: const LinearGradient(
//                     colors: [MkColors.periwinkle, MkColors.violet],
//                   ),
//                   boxShadow: [
//                     BoxShadow(
//                       color: MkColors.violet.withValues(alpha: 0.40),
//                       blurRadius: 10,
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
// }

// // 8. Glass Icon Button
// class MkGlassIconButton extends StatelessWidget {
//   final IconData icon;
//   final int badgeCount;
//   final String? tooltip;
//   final VoidCallback onTap;

//   const MkGlassIconButton({
//     super.key,
//     required this.icon,
//     this.badgeCount = 0,
//     this.tooltip,
//     required this.onTap,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return MkSpringPressable(
//       onTap: onTap,
//       child: Stack(
//         clipBehavior: Clip.none,
//         children: [
//           ClipOval(
//             child: BackdropFilter(
//               filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
//               child: Container(
//                 width: 40,
//                 height: 40,
//                 decoration: BoxDecoration(
//                   shape: BoxShape.circle,
//                   color: Colors.white.withValues(alpha: 0.74),
//                   border: Border.all(
//                     color: Colors.white.withValues(alpha: 0.92),
//                   ),
//                 ),
//                 child: Icon(icon, size: 19, color: MkColors.ink),
//               ),
//             ),
//           ),
//           if (badgeCount > 0)
//             Positioned(
//               top: 4,
//               right: 4,
//               child: Container(
//                 padding:
//                     const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
//                 decoration: const BoxDecoration(
//                   color: MkColors.liveRed,
//                   shape: BoxShape.circle,
//                 ),
//                 child: Text(
//                   '$badgeCount',
//                   style: const TextStyle(
//                     fontSize: 9,
//                     fontWeight: FontWeight.w800,
//                     color: Colors.white,
//                   ),
//                 ),
//               ),
//             ),
//         ],
//       ),
//     );
//   }
// }

// // 9. Bobbing Pastel Cloud Mascot (Keynix / Whisp reference)
// class MkBobbingMascot extends StatefulWidget {
//   final VoidCallback onTap;
//   const MkBobbingMascot({super.key, required this.onTap});

//   @override
//   State<MkBobbingMascot> createState() => _MkBobbingMascotState();
// }

// class _MkBobbingMascotState extends State<MkBobbingMascot>
//     with SingleTickerProviderStateMixin {
//   late final AnimationController _controller;

//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: const Duration(seconds: 3),
//     )..repeat(reverse: true);
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: widget.onTap,
//       child: AnimatedBuilder(
//         animation: _controller,
//         builder: (context, child) {
//           final bob = Curves.easeInOutSine.transform(_controller.value) * 4 - 2;
//           return Transform.translate(offset: Offset(0, bob), child: child);
//         },
//         child: Container(
//           width: 48,
//           height: 48,
//           decoration: BoxDecoration(
//             shape: BoxShape.circle,
//             gradient: const LinearGradient(
//               begin: Alignment.topLeft,
//               end: Alignment.bottomRight,
//               colors: [
//                 Color(0xFF8EB8FF),
//                 Color(0xFFD9A8FF),
//                 Color(0xFFFFB8DC),
//               ],
//             ),
//             border: Border.all(color: Colors.white, width: 2),
//             boxShadow: [
//               BoxShadow(
//                 color: MkColors.violet.withValues(alpha: 0.30),
//                 blurRadius: 16,
//                 offset: const Offset(0, 6),
//               ),
//             ],
//           ),
//           child: Center(
//             child: Container(
//               width: 25,
//               height: 19,
//               decoration: BoxDecoration(
//                 color: Colors.white.withValues(alpha: 0.90),
//                 borderRadius: BorderRadius.circular(14),
//               ),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   _eye(),
//                   const SizedBox(width: 5),
//                   _eye(),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   Widget _eye() => Container(
//         width: 5,
//         height: 5,
//         decoration: const BoxDecoration(
//           color: MkColors.ink,
//           shape: BoxShape.circle,
//         ),
//       );
// }

// // 10. Crown & Mountain Silhouette Painter
// class _MkCrownMountainPainter extends CustomPainter {
//   @override
//   void paint(Canvas canvas, Size size) {
//     final mountain = Path()
//       ..moveTo(0, size.height)
//       ..lineTo(size.width * 0.34, size.height * 0.30)
//       ..lineTo(size.width * 0.65, size.height * 0.78)
//       ..lineTo(size.width * 0.86, size.height * 0.46)
//       ..lineTo(size.width, size.height)
//       ..close();

//     final mp = Paint()
//       ..shader = LinearGradient(
//         begin: Alignment.topCenter,
//         end: Alignment.bottomCenter,
//         colors: [
//           Colors.white.withValues(alpha: 0.24),
//           Colors.white.withValues(alpha: 0.02),
//         ],
//       ).createShader(Offset.zero & size);
//     canvas.drawPath(mountain, mp);

//     final crown = Path()
//       ..moveTo(size.width * 0.42, size.height * 0.28)
//       ..lineTo(size.width * 0.50, size.height * 0.10)
//       ..lineTo(size.width * 0.58, size.height * 0.24)
//       ..lineTo(size.width * 0.66, size.height * 0.10)
//       ..lineTo(size.width * 0.74, size.height * 0.28)
//       ..close();

//     final cp = Paint()
//       ..color = MkColors.champagne.withValues(alpha: 0.35)
//       ..style = PaintingStyle.fill;
//     canvas.drawPath(crown, cp);
//   }

//   @override
//   bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
// }

// // ═════════════════════════════════════════════════════════════════════════════
// // SPRING FROSTED BOTTOM SHEETS
// // ═════════════════════════════════════════════════════════════════════════════
// class MkSpringSheetShell extends StatelessWidget {
//   final Widget child;
//   const MkSpringSheetShell({super.key, required this.child});

//   @override
//   Widget build(BuildContext context) {
//     return TweenAnimationBuilder<double>(
//       tween: Tween(begin: 0.0, end: 1.0),
//       duration: const Duration(milliseconds: 420),
//       curve: MkMotion.easeSpring,
//       builder: (context, v, widget) {
//         return Transform.translate(
//           offset: Offset(0, (1 - v) * 90),
//           child: Opacity(
//             opacity: v.clamp(0.0, 1.0),
//             child: widget,
//           ),
//         );
//       },
//       child: ClipRRect(
//         borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
//         child: BackdropFilter(
//           filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
//           child: Container(
//             padding: const EdgeInsets.fromLTRB(22, 16, 22, 30),
//             decoration: BoxDecoration(
//               gradient: LinearGradient(
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//                 colors: [
//                   Colors.white.withValues(alpha: 0.96),
//                   const Color(0xFFF3EEFF).withValues(alpha: 0.96),
//                 ],
//               ),
//               border: Border.all(
//                 color: Colors.white,
//                 width: 1.5,
//               ),
//             ),
//             child: SafeArea(
//               top: false,
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Container(
//                     width: 42,
//                     height: 4,
//                     decoration: BoxDecoration(
//                       color: MkColors.muted.withValues(alpha: 0.28),
//                       borderRadius: BorderRadius.circular(4),
//                     ),
//                   ),
//                   const SizedBox(height: 18),
//                   Flexible(child: child),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }
// }

// class _WinnerDetailSheet extends StatelessWidget {
//   final MkWinnerItem winner;
//   const _WinnerDetailSheet({required this.winner});

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           width: 64,
//           height: 64,
//           decoration: BoxDecoration(
//             shape: BoxShape.circle,
//             gradient: LinearGradient(colors: winner.sashColors),
//             boxShadow: [
//               BoxShadow(
//                 color: winner.sashColors.last.withValues(alpha: 0.4),
//                 blurRadius: 20,
//                 offset: const Offset(0, 8),
//               ),
//             ],
//           ),
//           child: const Icon(
//             Icons.emoji_events_rounded,
//             size: 32,
//             color: Colors.white,
//           ),
//         ),
//         const SizedBox(height: 14),
//         Text(
//           winner.name,
//           style: const TextStyle(
//             fontSize: 22,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         Text(
//           '${winner.title} · ${winner.district}',
//           style: const TextStyle(
//             fontSize: 13,
//             fontWeight: FontWeight.w600,
//             color: MkColors.periwinkle,
//           ),
//         ),
//         const SizedBox(height: 14),
//         Container(
//           padding: const EdgeInsets.all(14),
//           decoration: BoxDecoration(
//             color: Colors.white.withValues(alpha: 0.8),
//             borderRadius: BorderRadius.circular(18),
//             border: Border.all(color: Colors.white),
//           ),
//           child: Column(
//             children: [
//               Text(
//                 '"${winner.quote}"',
//                 textAlign: TextAlign.center,
//                 style: const TextStyle(
//                   fontSize: 13.5,
//                   fontStyle: FontStyle.italic,
//                   fontFamily: 'Georgia',
//                   color: MkColors.ink,
//                 ),
//               ),
//               const SizedBox(height: 8),
//               Text(
//                 'Advocacy Cause: ${winner.cause}',
//                 style: const TextStyle(
//                   fontSize: 12,
//                   fontWeight: FontWeight.w600,
//                   color: MkColors.muted,
//                 ),
//               ),
//             ],
//           ),
//         ),
//         const SizedBox(height: 18),
//         _DarkPillButton(
//           label: 'Close Legacy View',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }
// }

// class _ScheduleDetailSheet extends StatelessWidget {
//   final MkScheduleItem schedule;
//   const _ScheduleDetailSheet({required this.schedule});

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           schedule.round,
//           style: const TextStyle(
//             fontSize: 12,
//             fontWeight: FontWeight.w700,
//             color: MkColors.periwinkle,
//           ),
//         ),
//         const SizedBox(height: 4),
//         Text(
//           schedule.title,
//           style: const TextStyle(
//             fontSize: 21,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         const SizedBox(height: 12),
//         _infoRow(Icons.calendar_today_rounded,
//             '${schedule.date} · ${schedule.time}'),
//         const SizedBox(height: 8),
//         _infoRow(
//             Icons.location_on_outlined, '${schedule.venue}, ${schedule.city}'),
//         const SizedBox(height: 18),
//         _DarkPillButton(
//           label: schedule.isRegistered
//               ? 'Audition Slot Confirmed ✓'
//               : 'Request Slot Confirmation',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }
// }

// class _SponsorDetailSheet extends StatelessWidget {
//   final MkSponsorItem sponsor;
//   final MkEdition edition;
//   const _SponsorDetailSheet({required this.sponsor, required this.edition});

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           width: 56,
//           height: 56,
//           decoration: BoxDecoration(
//             shape: BoxShape.circle,
//             gradient: LinearGradient(colors: sponsor.colors),
//           ),
//           child:
//               const Icon(Icons.diamond_outlined, color: Colors.white, size: 26),
//         ),
//         const SizedBox(height: 12),
//         Text(
//           sponsor.name,
//           style: const TextStyle(
//             fontSize: 21,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         Text(
//           '${sponsor.tier} · ${sponsor.category}',
//           style: const TextStyle(
//             fontSize: 12.5,
//             fontWeight: FontWeight.w600,
//             color: MkColors.periwinkle,
//           ),
//         ),
//         const SizedBox(height: 12),
//         Text(
//           'Contestant Perk: ${sponsor.offer}',
//           textAlign: TextAlign.center,
//           style: const TextStyle(fontSize: 13.5, color: MkColors.muted),
//         ),
//         const SizedBox(height: 18),
//         _DarkPillButton(
//           label: 'Close',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }
// }

// class _InquirySheet extends StatelessWidget {
//   final MkEdition edition;
//   const _InquirySheet({required this.edition});

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         const Icon(Icons.handshake_rounded, size: 34, color: MkColors.violet),
//         const SizedBox(height: 10),
//         const Text(
//           'Partner Inquiry',
//           style: TextStyle(
//             fontSize: 20,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         const SizedBox(height: 6),
//         Text(
//           'Connect with the ${edition.title} organizing committee for sponsorship decks and booth allocations.',
//           textAlign: TextAlign.center,
//           style: const TextStyle(fontSize: 13, color: MkColors.muted),
//         ),
//         const SizedBox(height: 18),
//         _DarkPillButton(
//           label: 'Submit Inquiry',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }
// }

// class _AnnouncementSheet extends StatelessWidget {
//   final MkAnnouncementItem item;
//   const _AnnouncementSheet({required this.item});

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(
//           '${item.tag} · ${item.date}',
//           style: const TextStyle(
//             fontSize: 11.5,
//             fontWeight: FontWeight.w700,
//             color: MkColors.periwinkle,
//           ),
//         ),
//         const SizedBox(height: 6),
//         Text(
//           item.title,
//           style: const TextStyle(
//             fontSize: 19,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         const SizedBox(height: 10),
//         Text(
//           item.body,
//           style: const TextStyle(
//             fontSize: 13.5,
//             height: 1.45,
//             color: MkColors.muted,
//           ),
//         ),
//         const SizedBox(height: 18),
//         _DarkPillButton(
//           label: 'Acknowledge Dispatch',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }
// }

// class _QuickActionSheet extends StatelessWidget {
//   final String title;
//   const _QuickActionSheet({required this.title});

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Text(
//           title,
//           style: const TextStyle(
//             fontSize: 20,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         const SizedBox(height: 6),
//         const Text(
//           'Fast-track your Miss Karnataka preparation workflow.',
//           style: TextStyle(fontSize: 13, color: MkColors.muted),
//         ),
//         const SizedBox(height: 16),
//         _sheetTile(Icons.cloud_upload_rounded, 'Upload Audition Portfolio'),
//         const SizedBox(height: 10),
//         _sheetTile(
//             Icons.auto_awesome_rounded, 'Generate Bio in Kannada & English'),
//         const SizedBox(height: 18),
//         _DarkPillButton(
//           label: 'Continue',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }

//   Widget _sheetTile(IconData icon, String label) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
//       decoration: BoxDecoration(
//         color: Colors.white.withValues(alpha: 0.82),
//         borderRadius: BorderRadius.circular(18),
//         border: Border.all(color: Colors.white),
//       ),
//       child: Row(
//         children: [
//           Icon(icon, size: 18, color: MkColors.periwinkle),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Text(
//               label,
//               style: const TextStyle(
//                 fontSize: 13.5,
//                 fontWeight: FontWeight.w600,
//                 color: MkColors.ink,
//               ),
//             ),
//           ),
//           const Icon(Icons.add_circle_outline_rounded,
//               size: 19, color: MkColors.muted),
//         ],
//       ),
//     );
//   }
// }

// class _EditionPickerSheet extends StatelessWidget {
//   final int selectedIndex;
//   final ValueChanged<int> onSelected;

//   const _EditionPickerSheet({
//     required this.selectedIndex,
//     required this.onSelected,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const Text(
//           'Switch Season Edition',
//           style: TextStyle(
//             fontSize: 20,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         const SizedBox(height: 12),
//         for (int i = 0; i < MkMockData.editions.length; i++)
//           Padding(
//             padding: const EdgeInsets.only(bottom: 10),
//             child: GestureDetector(
//               onTap: () => onSelected(i),
//               child: Container(
//                 padding: const EdgeInsets.all(14),
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(20),
//                   gradient:
//                       LinearGradient(colors: MkMockData.editions[i].gradient),
//                   boxShadow: [
//                     BoxShadow(
//                       color: MkMockData.editions[i].gradient.last
//                           .withValues(alpha: 0.25),
//                       blurRadius: 14,
//                       offset: const Offset(0, 6),
//                     ),
//                   ],
//                 ),
//                 child: Row(
//                   children: [
//                     const Icon(Icons.workspace_premium_rounded,
//                         color: Colors.white),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Text(
//                             MkMockData.editions[i].title,
//                             style: const TextStyle(
//                               fontSize: 15,
//                               fontWeight: FontWeight.w800,
//                               color: Colors.white,
//                             ),
//                           ),
//                           Text(
//                             MkMockData.editions[i].editionLabel,
//                             style: TextStyle(
//                               fontSize: 11.5,
//                               color: Colors.white.withValues(alpha: 0.85),
//                             ),
//                           ),
//                         ],
//                       ),
//                     ),
//                     if (selectedIndex == i)
//                       const Icon(Icons.check_circle_rounded,
//                           color: Colors.white),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//       ],
//     );
//   }
// }

// class _JourneyOverviewSheet extends StatelessWidget {
//   final MkEdition edition;
//   final double progress;
//   const _JourneyOverviewSheet({required this.edition, required this.progress});

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         const Icon(Icons.auto_stories_rounded,
//             size: 34, color: MkColors.violet),
//         const SizedBox(height: 10),
//         Text(
//           edition.title,
//           style: const TextStyle(
//             fontSize: 20,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         const SizedBox(height: 4),
//         Text(
//           'Application Progress: ${(progress * 100).round()}%',
//           style: const TextStyle(
//             fontSize: 13,
//             fontWeight: FontWeight.w600,
//             color: MkColors.periwinkle,
//           ),
//         ),
//         const SizedBox(height: 16),
//         _DarkPillButton(
//           label: 'Open Full Contestant Journey',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }
// }

// class _BroadcastLiveSheet extends StatelessWidget {
//   final MkEdition edition;
//   const _BroadcastLiveSheet({required this.edition});

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       children: [
//         Container(
//           padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
//           decoration: BoxDecoration(
//             color: MkColors.liveRed,
//             borderRadius: BorderRadius.circular(12),
//           ),
//           child: const Text(
//             'LIVE STREAM',
//             style: TextStyle(
//               fontSize: 10,
//               fontWeight: FontWeight.w800,
//               color: Colors.white,
//             ),
//           ),
//         ),
//         const SizedBox(height: 12),
//         Text(
//           '${edition.title} Stage',
//           style: const TextStyle(
//             fontSize: 20,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         const SizedBox(height: 6),
//         const Text(
//           'Backstage rehearsals and judge introductions are streaming now.',
//           textAlign: TextAlign.center,
//           style: TextStyle(fontSize: 13, color: MkColors.muted),
//         ),
//         const SizedBox(height: 18),
//         _DarkPillButton(
//           label: 'Enter Live Auditorium',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }
// }

// class _CourtArchiveSheet extends StatelessWidget {
//   const _CourtArchiveSheet();

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const Text(
//           'Miss Karnataka Legacy Court',
//           style: TextStyle(
//             fontSize: 20,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         const SizedBox(height: 12),
//         for (final w in MkMockData.winners)
//           ListTile(
//             contentPadding: EdgeInsets.zero,
//             leading: CircleAvatar(
//               backgroundColor: w.sashColors.last,
//               child:
//                   const Icon(Icons.emoji_events, color: Colors.white, size: 18),
//             ),
//             title: Text(
//               w.name,
//               style: const TextStyle(fontWeight: FontWeight.w700),
//             ),
//             subtitle: Text('${w.title} · ${w.district}'),
//           ),
//         const SizedBox(height: 8),
//         _DarkPillButton(
//           label: 'Close',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }
// }

// class _NotificationSheet extends StatelessWidget {
//   const _NotificationSheet();

//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       mainAxisSize: MainAxisSize.min,
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         const Text(
//           'Notifications',
//           style: TextStyle(
//             fontSize: 20,
//             fontWeight: FontWeight.w800,
//             color: MkColors.ink,
//           ),
//         ),
//         const SizedBox(height: 12),
//         _sheetNotice(Icons.campaign_rounded,
//             'Mangaluru Audition slot confirmation is now open.'),
//         const SizedBox(height: 10),
//         _sheetNotice(Icons.payments_rounded,
//             'Season entry fee receipt #MK26-8841 generated.'),
//         const SizedBox(height: 18),
//         _DarkPillButton(
//           label: 'Mark All Read',
//           onTap: () => Navigator.pop(context),
//         ),
//       ],
//     );
//   }

//   Widget _sheetNotice(IconData icon, String text) {
//     return Container(
//       padding: const EdgeInsets.all(13),
//       decoration: BoxDecoration(
//         color: Colors.white.withValues(alpha: 0.82),
//         borderRadius: BorderRadius.circular(18),
//       ),
//       child: Row(
//         children: [
//           Icon(icon, size: 18, color: MkColors.violet),
//           const SizedBox(width: 10),
//           Expanded(
//             child: Text(
//               text,
//               style: const TextStyle(
//                   fontSize: 13,
//                   color: MkColors.ink,
//                   fontWeight: FontWeight.w500),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

// class _DarkPillButton extends StatelessWidget {
//   final String label;
//   final VoidCallback onTap;

//   const _DarkPillButton({required this.label, required this.onTap});

//   @override
//   Widget build(BuildContext context) {
//     return SizedBox(
//       width: double.infinity,
//       height: 52,
//       child: ElevatedButton(
//         onPressed: onTap,
//         style: ElevatedButton.styleFrom(
//           backgroundColor: MkColors.ink,
//           foregroundColor: Colors.white,
//           elevation: 0,
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(28),
//           ),
//         ),
//         child: Text(
//           label,
//           style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
//         ),
//       ),
//     );
//   }
// }

// Widget _infoRow(IconData icon, String text) {
//   return Row(
//     children: [
//       Icon(icon, size: 16, color: MkColors.periwinkle),
//       const SizedBox(width: 8),
//       Expanded(
//         child: Text(
//           text,
//           style: const TextStyle(
//             fontSize: 13,
//             fontWeight: FontWeight.w600,
//             color: MkColors.ink,
//           ),
//         ),
//       ),
//     ],
//   );
// }
