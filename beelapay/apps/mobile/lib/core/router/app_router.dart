import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/pin_setup_screen.dart';
import '../../features/auth/presentation/app_lock_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/security_settings_screen.dart';
import '../../features/profile/presentation/help_support_screen.dart';
import '../../features/kyc/presentation/kyc_screen.dart';
import '../../features/wallet/presentation/wallet_list_screen.dart';
import '../../features/wallet/presentation/wallet_detail_screen.dart';
import '../../features/wallet/presentation/add_money_screen.dart';
import '../../features/wallet/presentation/receive_money_screen.dart';
import '../../features/family/presentation/family_screen.dart';
import '../../features/family/presentation/spending_limits_screen.dart';
import '../../features/fx/presentation/fx_screen.dart';
import '../../features/payments/presentation/payments_screen.dart';
import '../../features/payments/presentation/send_money_screen.dart';
import '../../features/payments/presentation/beneficiaries_screen.dart';
import '../../features/payments/presentation/transaction_history_screen.dart';
import '../../features/payments/presentation/transaction_detail_screen.dart';
import '../../features/payments/presentation/notifications_screen.dart';
import '../../features/merchants/presentation/merchant_pay_screen.dart';
import '../../features/merchants/presentation/qr_scanner_screen.dart';
import '../../features/cards/presentation/cards_screen.dart';
import '../../features/savings/presentation/savings_screen.dart';
import '../security/app_lock_controller.dart';
import '../widgets/beelapay_widgets.dart';

/// Routes reachable without an authenticated session.
const _publicRoutes = {'/splash', '/onboarding', '/login', '/register', '/forgot-password'};

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: _GoRouterRefreshNotifier(ref),
    redirect: (context, state) {
      final authStatus = ref.read(authControllerProvider).status;
      final lockState = ref.read(appLockControllerProvider);
      final path = state.matchedLocation;

      if (path == '/splash') return null; // splash itself decides where to go next

      if (authStatus != AuthStatus.authenticated) {
        return _publicRoutes.contains(path) ? null : '/login';
      }
      // Authenticated from here on: never allow drifting back to a public
      // auth route, and never show app content while locked.
      if (_publicRoutes.contains(path)) return '/';
      if (lockState == AppLockState.locked) return '/app-lock';
      if (path == '/app-lock' && lockState == AppLockState.unlocked) return '/';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (context, state) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(path: '/forgot-password', builder: (context, state) => const ForgotPasswordScreen()),
      GoRoute(path: '/app-lock', builder: (context, state) => const AppLockScreen()),
      GoRoute(
        path: '/pin-setup',
        builder: (context, state) => PinSetupScreen(isChange: state.uri.queryParameters['change'] == 'true'),
      ),

      ShellRoute(
        builder: (context, state, child) => _AppShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (context, state) => const DashboardScreen()),
          GoRoute(path: '/wallet', builder: (context, state) => const WalletListScreen()),
          GoRoute(path: '/family', builder: (context, state) => const FamilyScreen()),
          GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
        ],
      ),

      GoRoute(
        path: '/wallet/:id',
        builder: (context, state) => WalletDetailScreen(walletId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/add-money',
        builder: (context, state) => AddMoneyScreen(walletId: state.uri.queryParameters['walletId']),
      ),
      GoRoute(path: '/receive-money', builder: (context, state) => const ReceiveMoneyScreen()),
      GoRoute(
        path: '/send-money',
        builder: (context, state) => SendMoneyScreen(
          initialSourceWalletId: state.uri.queryParameters['from'],
          prefillDestinationWalletId: state.uri.queryParameters['to'],
        ),
      ),
      GoRoute(path: '/beneficiaries', builder: (context, state) => const BeneficiariesScreen()),
      GoRoute(path: '/transactions', builder: (context, state) => const TransactionHistoryScreen()),
      GoRoute(
        path: '/transactions/:id',
        builder: (context, state) => TransactionDetailScreen(paymentId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/notifications', builder: (context, state) => const NotificationsScreen()),
      GoRoute(path: '/payments', builder: (context, state) => const PaymentsScreen()),
      GoRoute(path: '/cards', builder: (context, state) => const CardsScreen()),
      GoRoute(path: '/savings', builder: (context, state) => const SavingsScreen()),
      GoRoute(path: '/fx', builder: (context, state) => const FxScreen()),
      GoRoute(path: '/kyc', builder: (context, state) => const KycScreen()),
      GoRoute(path: '/security', builder: (context, state) => const SecuritySettingsScreen()),
      GoRoute(path: '/help', builder: (context, state) => const HelpSupportScreen()),
      GoRoute(
        path: '/merchants/pay',
        builder: (context, state) => MerchantPayScreen(initialReference: state.uri.queryParameters['ref']),
      ),
      GoRoute(path: '/scan', builder: (context, state) => const QrScannerScreen()),
      GoRoute(
        path: '/family/:familyId/members/:userId/limits',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return SpendingLimitsScreen(
            familyId: state.pathParameters['familyId']!,
            userId: state.pathParameters['userId']!,
            memberLabel: extra['memberLabel'] as String? ?? 'member',
            currentDailyLimitMinor: extra['dailyLimitMinor'] as String?,
            currentMonthlyLimitMinor: extra['monthlyLimitMinor'] as String?,
          );
        },
      ),
      GoRoute(
        path: '/family/invitations/accept',
        redirect: (context, state) => '/family', // FamilyScreen's own "Have an invitation?" field takes the token
      ),
    ],
  );
});

/// Bridges Riverpod state changes (auth status, app-lock state) into
/// GoRouter's `Listenable`-based refresh mechanism, so `redirect` re-runs
/// the moment either changes — e.g. the instant a 401 flips
/// `AuthController` to `unauthenticated`, the router immediately redirects
/// to `/login` rather than waiting for the next manual navigation.
class _GoRouterRefreshNotifier extends ChangeNotifier {
  _GoRouterRefreshNotifier(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
    ref.listen(appLockControllerProvider, (_, __) => notifyListeners());
  }
}

/// Bottom-nav shell for the four always-reachable top-level destinations.
/// Every other screen is pushed on top of this shell (so it keeps its own
/// back button) rather than becoming a fifth tab — matching the brief's
/// distinct-screen list without cluttering the primary navigation.
class _AppShell extends StatelessWidget {
  const _AppShell({required this.child});
  final Widget child;

  static const _tabs = ['/', '/wallet', '/family', '/profile'];

  int _indexForLocation(String location) {
    final index = _tabs.indexWhere((t) => location == t || (t != '/' && location.startsWith(t)));
    return index == -1 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = _indexForLocation(location);
    return Scaffold(
      body: Column(
        children: [
          const ConnectivityBanner(),
          Expanded(child: child),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (index) => context.go(_tabs[index]),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_rounded), label: 'Wallets'),
          BottomNavigationBarItem(icon: Icon(Icons.family_restroom_rounded), label: 'Family'),
          BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
