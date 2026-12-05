import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:workmate/core/presentation/routes/route_names.dart';
import 'package:workmate/features/auth/presentation/on_boarding/logic/on_boarding_cubit.dart';
import 'package:workmate/features/home/presentation/logic/home_cubit.dart';
import 'package:workmate/features/home/presentation/view/home_screen.dart';
import 'package:workmate/core/di/core_di_container.dart';
import '../../../features/attendance/presentation/attendance/logic/attendance_screen_cubit.dart';
import '../../../features/attendance/presentation/attendance/view/screen/attendance_screen.dart';
import '../../../features/attendance/presentation/clock_in/logic/ClockInFlowCubit.dart';
import '../../../features/attendance/presentation/clock_in/view/screen/LocationScreen.dart';
import '../../../features/attendance/presentation/clock_in/view/screen/camera_preview_screen.dart';
import '../../../features/attendance/presentation/clock_in/view/screen/conformation_camera_screen.dart';
import '../../../features/attendance/presentation/details_history_card/logic/details_history_card_cubit.dart';
import '../../../features/attendance/presentation/details_history_card/view/details_history_card.dart';
import '../../../features/auth/presentation/login/logic/login_cubit.dart';
import '../../../features/auth/presentation/login/view/screen/login_screen.dart';
import '../../../features/auth/presentation/on_boarding/view/on_boarding_page.dart';
import '../../../features/auth/presentation/register/signup/logic/sign_up_cubit.dart';
import '../../../features/auth/presentation/register/signup/view/screen/sign_up_screen.dart';
import '../../../features/expense/presentation/submit/logic/submit_expense_cubit.dart';
import '../../../features/expense/presentation/submit/view/screen/submit_expense_screen.dart';
import '../../../features/expense/presentation/summary/logic/expenses_summary_cubit.dart';
import '../../../features/expense/presentation/summary/view/screen/expenses_summary_screen.dart';
import '../../../features/chat/domain/entity/chat_contact.dart';
import '../../../features/chat/presentation/chat/logic/chat_cubit.dart';
import '../../../features/chat/presentation/chat/view/chat_screen.dart';
import '../../../features/chat/presentation/conversations/logic/conversations_cubit.dart';
import '../../../features/chat/presentation/conversations/view/conversations_screen.dart';
import '../../../features/leave/presentation/submit/logic/submit_leave_cubit.dart';
import '../../../features/leave/presentation/submit/view/screen/submit_leave_screen.dart';
import '../../../features/leave/presentation/summary/logic/leave_summary_cubit.dart';
import '../../../features/leave/presentation/summary/view/screen/leave_summary_screen.dart';
import '../../../features/profile/domain/entity/payroll.dart';
import '../../../features/profile/presentation/office_assets/logic/office_assets_cubit.dart';
import '../../../features/profile/presentation/office_assets/view/screen/office_assets_screen.dart';
import '../../../features/profile/presentation/payroll/logic/payroll_cubit.dart';
import '../../../features/profile/presentation/payroll/view/screen/payroll_details_screen.dart';
import '../../../features/profile/presentation/payroll/view/screen/payroll_history_screen.dart';
import '../../../features/profile/presentation/personal_data/logic/personal_data_cubit.dart';
import '../../../features/profile/presentation/personal_data/view/screen/personal_data_screen.dart';
import '../../../features/profile/presentation/profile/logic/profile_cubit.dart';
import '../../../features/profile/presentation/profile/view/screen/profile_screen.dart';
import '../../../features/task/presentation/login/task_cubit.dart';
import '../../../features/task/presentation/login/task_detail_cubit.dart';
import '../../../features/task/presentation/view/task_detail_screen.dart';
import '../../../features/task/presentation/view/task_screen.dart';
import '../design_system/model/task_model.dart';
import 'config/auth_state_notifIer.dart';
import 'main_navigation/presentation/screens/main_wrapper_screen.dart';

final GoRouter router = GoRouter(
  refreshListenable: AuthStateNotifier.instance,
  redirect: _handleRedirect,
  initialLocation: RouteNames.onboarding,
  debugLogDiagnostics: true,
  errorBuilder: (context, state) => _ErrorScreen(
    error: state.error?.toString() ?? 'Page not found',
    path: state.uri.toString(),
  ),
  routes: [
    // ═══════════════════════════════════════════
    // ONBOARDING (Single Route - 4 Pages in Pager)
    // ═══════════════════════════════════════════
    GoRoute(
      path: RouteNames.onboarding,
      name: 'onboarding',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<OnboardingCubit>(),
        child: const OnBoardingPage(),
      ),
    ),

    // ═══════════════════════════════════════════
    // AUTH ROUTES
    // ═══════════════════════════════════════════
    GoRoute(
      path: RouteNames.login,
      name: 'login',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<LoginCubit>(),
        child: const LoginScreen(),
      ),
    ),
    GoRoute(
      path: RouteNames.register,
      name: 'register',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<SignUpCubit>(),
        child: const SignUpScreen(),
      ),
    ),

    // ═══════════════════════════════════════════
    // PROFILE ROUTES
    // ═══════════════════════════════════════════
    GoRoute(
      path: RouteNames.profile,
      name: 'profile',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<ProfileCubit>()..getProfile(),
        child: const ProfileScreen(),
      ),
    ),

    GoRoute(
      path: RouteNames.personalData,
      name: 'personal_data',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<PersonalDataCubit>()..loadProfile(),
        child: const PersonalDataScreen(),
      ),
    ),

    GoRoute(
      path: RouteNames.payrollHistory,
      name: 'payroll_history',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<PayrollCubit>()..loadPayrollHistory(),
        child: const PayrollHistoryScreen(),
      ),
    ),

    GoRoute(
      path: RouteNames.payrollDetails,
      name: 'payroll_details',
      builder: (context, state) {
        final payroll = state.extra as Payroll;
        return BlocProvider(
          create: (_) => sl<PayrollCubit>()..selectPayroll(payroll),
          child: PayrollDetailsScreen(payroll: payroll),
        );
      },
    ),

    GoRoute(
      path: RouteNames.officeAssets,
      name: 'office_assets',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<OfficeAssetsCubit>()..loadAssets(),
        child: const OfficeAssetsScreen(),
      ),
    ),

    // ═══════════════════════════════════════════
    // EXPENSE ROUTES
    // ═══════════════════════════════════════════
    GoRoute(
      path: RouteNames.submitExpense,
      name: 'submit_expense',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<SubmitExpenseCubit>(),
        child: const SubmitExpenseScreen(),
      ),
    ),

    ShellRoute(
      builder: (context, state, child) {
        return BlocProvider<ClockInFlowCubit>(
          create: (context) => sl<ClockInFlowCubit>(),
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: RouteNames.clockInMap,
          name: 'clockInMap',
          builder: (context, state) => const ClockInLocationScreen(),
        ),

        GoRoute(
          path: RouteNames.selfieCamera,
          name: 'selfieCamera',
          builder: (context, state) => const CameraPreviewScreen(),
        ),

        GoRoute(
          path: RouteNames.confirmationScreen,
          name: 'confirmationScreen',
          builder: (context, state) => const ConfirmationScreen(),
        ),
      ],
    ),
    GoRoute(
      name: RouteNames.attendanceDetailsName,
      path: RouteNames.attendanceDetails,
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return BlocProvider(
          create: (_) => sl<DetailsHistoryCardCubit>()..loadDetailsById(id),
          child: DetailsHistoryCard(attendanceId: id),
        );
      },
    ),
    // ═══════════════════════════════════════════
    // LEAVE ROUTES
    // ═══════════════════════════════════════════
    GoRoute(
      path: RouteNames.submitLeave,
      name: 'submit_leave',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<SubmitLeaveCubit>()..loadLeaveTypes(),
        child: const SubmitLeaveScreen(),
      ),
    ),


    // ═══════════════════════════════════════════
    // CHAT ROUTES
    // ═══════════════════════════════════════════
    GoRoute(
      path: RouteNames.chatScreen,
      name: 'chat',
      builder: (context, state) => BlocProvider(
        create: (_) => sl<ConversationsCubit>()..load(),
        child: const ConversationsScreen(),
      ),
    ),
    GoRoute(
      path: RouteNames.chatRoom,
      name: 'chat_room',
      builder: (context, state) {
        final contact = state.extra as ChatContact;
        return BlocProvider(
          create: (_) => sl<ChatCubit>(param1: contact.id)..load(),
          child: ChatScreen(contact: contact),
        );
      },
    ),

    // ═══════════════════════════════════════════
    // MAIN APP ROUTES
    // ═══════════════════════════════════════════
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainWrapperScreen(
          navigationShell: navigationShell,
        );
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.homeScreen,
              name: 'home',
              builder: (context, state) => BlocProvider(
                create: (_) => sl<HomeCubit>()..load(),
                child: const HomeScreen(),
              ),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.attendantScreen,
              name: 'attendant',
              builder: (context, state) => BlocProvider(
                create: (_) => sl<AttendanceScreenCubit>(),
                child: const AttendanceScreen(),
              ),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.taskScreen,
              name: 'task',
              builder: (context, state) => BlocProvider(
                create: (_) => sl<TaskCubit>()..loadTasks(),
                child: const TaskScreen(),
              ),
            ),

            GoRoute(
              path: RouteNames.taskDetailScreen,
              name: RouteNames.taskDetail,
              builder: (context, state) {
                final task = state.extra as TaskModel;

                return BlocProvider(
                  create: (_) => sl<TaskDetailCubit>(param1: task.id),
                  child: TaskDetailScreen(task: task),
                );
              },
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.expenseScreen,
              name: 'expense',
              builder: (context, state) => BlocProvider(
                create: (_) => sl<ExpensesSummaryCubit>()..loadExpenses(),
                child: const ExpensesSummaryScreen(),
              ),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: RouteNames.leaveScreen,
              name: 'leave',
              builder: (context, state) => BlocProvider(
                create: (_) => sl<LeaveSummaryCubit>()..loadSummary(),
                child: const LeaveSummaryScreen(),
              ),
            ),
          ],
        ),
      ],
    ),
  ],
);

String? _handleRedirect(BuildContext context, GoRouterState state) {
  final authState = AuthStateNotifier.instance;
  if (!authState.isInitialized) return null;

  final isLoggedIn = authState.isLoggedIn;
  final onboardingCompleted = authState.isOnboardingCompleted;
  final location = state.matchedLocation;

  final isAuthRoute = RouteNames.isAuthRoute(location);
  final isOnboardingRoute = RouteNames.isOnboardingRoute(location);
  final isProtectedRoute = RouteNames.isProtectedRoute(location);

  // CASE 1: User is LOGGED IN
  if (isLoggedIn) {
    if (isAuthRoute || isOnboardingRoute) {
      return RouteNames.homeScreen;
    }
    return null;
  }

  // CASE 2: NOT logged in, trying to access PROTECTED route
  if (isProtectedRoute) {
    if (!onboardingCompleted) {
      return RouteNames.onboarding;
    }
    return RouteNames.login;
  }

  // CASE 3: NOT logged in, Onboarding NOT complete
  if (!onboardingCompleted) {
    if (isOnboardingRoute) {
      return null;
    }
    return RouteNames.onboarding;
  }

  // CASE 4: NOT logged in, Onboarding COMPLETE
  if (isOnboardingRoute) {
    return RouteNames.login;
  }

  if (isAuthRoute) {
    return null;
  }

  return RouteNames.login;
}

class _ErrorScreen extends StatelessWidget {
  const _ErrorScreen({required this.error, required this.path});

  final String error;
  final String path;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 80, color: Colors.red),
              const SizedBox(height: 24),
              Text(
                '404',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Page Not Found',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              Text(
                'The page "$path" does not exist.',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () => context.go(RouteNames.login),
                icon: const Icon(Icons.home),
                label: const Text('Go to Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
