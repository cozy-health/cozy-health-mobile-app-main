import '../../../../core/widgets/state_art.dart';
import '../../data/native_billing_service.dart';
import '../../data/store_package_option.dart';
import '../widgets/settings_reference_scaffold.dart';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/cozy_colors.dart';
import '../../../../core/widgets/wellness_panel.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exceptions.dart';
import '../../../../core/services/local_db_service.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../auth/presentation/widgets/auth_ui.dart';
import '../../../../core/widgets/security_blur.dart';

class StudentVerificationScreen extends StatefulWidget {
  const StudentVerificationScreen({super.key});
  @override
  State<StudentVerificationScreen> createState() =>
      _StudentVerificationScreenState();
}

class _StudentVerificationScreenState extends State<StudentVerificationScreen> {
  final _institution = TextEditingController(),
      _email = TextEditingController();
  final _confirmation = TextEditingController();
  final _scroll = ScrollController();
  final _owner = LocalDbService().activeUserId;
  StreamSubscription<void>? _accountSubscription;
  bool _accountChanged = false;
  bool get _ownsAccount =>
      !_accountChanged && _owner == LocalDbService().activeUserId;
  Map<String, dynamic>? _application;
  Map<String, dynamic>? _eligibility;
  String? _challengeId;
  final _website = TextEditingController();
  List<Map<String, dynamic>> _schoolRequests = [];
  bool _requestSchool = false;
  bool _privacyExpanded = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;
  bool _enabled = false, _busy = false;
  bool _loading = true, _loadFailed = false, _resubmitting = false;
  String? _message;
  bool get _showForm =>
      !_loading && !_loadFailed && (_application == null || _resubmitting);
  bool get _canReapply {
    if (_application?['status'] == 'pending') return false;
    if (_eligibility != null) return _eligibility?['renewal_available'] == true;
    final status = _application?['status'];
    if (status == 'rejected' || status == 'expired') return true;
    final until = DateTime.tryParse(
      _application?['eligible_until']?.toString() ?? '',
    );
    return status == 'approved' &&
        until != null &&
        !until.isAfter(DateTime.now());
  }

  @override
  void initState() {
    super.initState();
    _accountSubscription = LocalDbService().accountChanges.listen((_) {
      if (!mounted || _owner == LocalDbService().activeUserId) return;
      _institution.clear();
      _email.clear();
      _confirmation.clear();
      setState(() {
        _accountChanged = true;
        _application = null;
        _eligibility = null;
        _challengeId = null;
        _message = null;
      });
    });
    _load();
  }

  @override
  void dispose() {
    _accountSubscription?.cancel();
    _resendTimer?.cancel();
    _website.dispose();
    _institution.dispose();
    _email.dispose();
    _confirmation.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted || !_ownsAccount) return;
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final response = await ApiClient().get('/student-verification');
      final schools = await ApiClient().get('/student-school-requests');
      if (!mounted || !_ownsAccount) return;
      final data = response.data as Map;
      setState(() {
        _schoolRequests = schools.data is Map && schools.data['data'] is List
            ? (schools.data['data'] as List)
                  .whereType<Map>()
                  .map((r) => Map<String, dynamic>.from(r))
                  .toList()
            : [];
        _enabled = data['enabled'] == true;
        _application = data['application'] == null
            ? null
            : Map<String, dynamic>.from(data['application'] as Map);
        _eligibility = data['eligibility'] is Map
            ? Map<String, dynamic>.from(data['eligibility'] as Map)
            : null;
        final challenge = data['email_challenge'];
        _challengeId = challenge is Map ? challenge['id'] as String? : null;
        _loading = false;
        _resubmitting = false;
      });
    } catch (_) {
      if (mounted && _ownsAccount) {
        setState(() {
          _loading = false;
          _loadFailed = true;
          _message = 'Could not load your application. Please retry.';
        });
      }
    }
  }

  String _failure(Object error, String fallback) {
    if (error is ApiException) return error.message;
    if (error is DioException && error.response?.data is Map) {
      final message = (error.response!.data as Map)['message'];
      if (message is String) return message;
    }
    return fallback;
  }

  void _returnToTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _requestEmail() async {
    if (_busy ||
        _resendSeconds > 0 ||
        !_enabled ||
        _email.text.trim().isEmpty ||
        !_ownsAccount) {
      return;
    }
    setState(() => _busy = true);
    try {
      final response = await ApiClient().post(
        '/student-verification/email',
        data: {'email': _email.text.trim()},
      );
      if (!mounted || !_ownsAccount) return;
      setState(() {
        _challengeId = (response.data as Map)['challenge_id'] as String?;
        _confirmation.clear();
        _message = 'Check your school inbox. Enter the code within 10 minutes.';
        _resendSeconds = 60;
        _resendTimer?.cancel();
        _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted || !_ownsAccount || _resendSeconds <= 1) {
            timer.cancel();
            if (mounted) setState(() => _resendSeconds = 0);
          } else {
            setState(() => _resendSeconds--);
          }
        });
      });
      _returnToTop();
    } catch (error) {
      if (mounted && _ownsAccount) {
        setState(
          () => _message = _failure(
            error,
            'Could not send verification. Retry or request to add your school.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmEmail() async {
    if (_busy || !_enabled || _challengeId == null || !_ownsAccount) return;
    final token = _confirmation.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(token)) {
      setState(
        () => _message = 'Enter the six-digit code from your school email.',
      );
      return;
    }
    final id = _challengeId!;
    setState(() => _busy = true);
    try {
      await ApiClient().post(
        '/student-verification/email/confirm',
        data: {'id': id, 'token': token},
      );
      if (!mounted || !_ownsAccount) return;
      setState(() {
        _confirmation.clear();
        _message =
            'Student eligibility verified. A separate store purchase is required for paid access.';
      });
      await _load();
      // The page is still scrolled to the code; the good news is at the top.
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    } catch (error) {
      if (mounted && _ownsAccount) {
        setState(
          () => _message = _failure(
            error,
            'Could not confirm. Check the code or request a new verification email.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitSchool() async {
    if (_busy || !_ownsAccount) return;
    final address = _email.text.trim();
    if (!address.contains('@') ||
        _institution.text.trim().isEmpty ||
        _website.text.trim().isEmpty) {
      setState(
        () => _message =
            'Enter your school email, institution name and official website.',
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ApiClient().post(
        '/student-school-requests',
        data: {
          'domain': address.split('@').last.toLowerCase(),
          'institution': _institution.text.trim(),
          'website': _website.text.trim(),
        },
      );
      if (!mounted || !_ownsAccount) return;
      setState(() {
        _requestSchool = false;
        _message =
            'School request submitted. Approval still requires you to verify your own mailbox.';
      });
      await _load();
    } catch (error) {
      if (mounted && _ownsAccount) {
        setState(
          () => _message = _failure(
            error,
            'Could not submit your school request. Please retry.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SecurityBlur(
    child: _ownsAccount
        ? _buildVerification(context)
        : const Scaffold(
            body: SafeArea(
              child: Center(
                child: Text(
                  'Account changed. Reopen Student verification from your settings.',
                ),
              ),
            ),
          ),
  );

  String _date(Object? value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    return date == null
        ? 'Not available'
        : DateFormat.yMMMd().format(date.toLocal());
  }

  String _status(Object? value) => switch (value) {
    'pending' => 'Awaiting review',
    'approved' => 'Approved',
    'rejected' => 'Not approved',
    'expired' => 'Expired',
    _ => 'Status unavailable',
  };

  Widget _section(
    BuildContext context,
    List<Widget> children, {
    bool tinted = false,
  }) {
    final w = context.cozyColors.wellness;
    return Padding(
      padding: EdgeInsets.only(bottom: w.gap),
      child: WellnessPanel(
        tinted: tinted,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(height: w.contentGap),
              children[i],
            ],
          ],
        ),
      ),
    );
  }

  Widget _heading(BuildContext context, String text) =>
      Text(text, style: Theme.of(context).textTheme.titleMedium);

  /// What Student includes. Prices are real store prices; none shows when the
  /// store has none.
  Widget _planCard(BuildContext context) {
    final billing = NativeBillingService.instance;
    final prices = {
      for (final option in StorePackageOption.fromProducts(
        billing.products,
        billing.catalog,
      ))
        if (option.tier == 'student') option.interval: option.product.price,
    };
    final month = prices[BillingInterval.monthly];
    final year = prices[BillingInterval.yearly];
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onPrimary;
    final body = theme.textTheme.bodyMedium?.copyWith(color: ink);
    Widget included(String text) => Row(
      children: [
        Icon(Icons.check_rounded, size: 16, color: ink),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: body)),
      ],
    );
    Widget pair(String left, String right) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: included(left)),
          const SizedBox(width: 10),
          Expanded(child: included(right)),
        ],
      ),
    );
    return Container(
      key: const ValueKey('student-plan-card'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Student plan',
                  style: theme.textTheme.titleMedium?.copyWith(color: ink),
                ),
              ),
              Icon(Icons.school_outlined, color: ink),
            ],
          ),
          if (month != null || year != null) ...[
            const SizedBox(height: 10),
            Text(
              month != null ? '$month a month' : '$year a year',
              style: theme.textTheme.headlineMedium?.copyWith(color: ink),
            ),
            if (month != null && year != null)
              Text('or $year a year', style: body),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, color: ink.withValues(alpha: .3)),
          const SizedBox(height: 2),
          pair('Mood check-ins', 'Journal and voice'),
          pair('Provider chat', 'Assessments'),
          pair('Challenges', 'Insights'),
        ],
      ),
    );
  }

  List<Widget> _privacyText() => const [
    Text(
      'Eligibility lasts 12 months; renewal opens 30 days before expiry. Your school email is private and never shared with providers.',
    ),
    Text(
      'This checks mailbox ownership, not current enrollment. Staff and alumni with working school mailboxes may qualify. Your school email is retained while eligible and for 90 days afterward; a protected email fingerprint prevents duplicate account claims until account deletion.',
    ),
    Text(
      'Questions or appeals: Team@cozyhealth.org. Student eligibility does not activate a paid plan; a separate store purchase is required.',
    ),
  ];

  Widget _plansAction() => AppButton(
    key: const ValueKey('student-return-plans'),
    text: 'Continue with Student',
    onPressed: () => context.go('/wellness/packages'),
  );

  Widget _sendCode({required bool code}) => AppButton(
    key: const ValueKey('student-email-request'),
    text: _resendSeconds > 0
        ? 'Resend in $_resendSeconds seconds'
        : code
        ? 'Send a new code'
        : 'Send code',
    isLoading: _busy && !code,
    role: code ? AppButtonRole.tertiary : AppButtonRole.primary,
    onPressed:
        _busy || _resendSeconds > 0 || (code && _email.text.trim().isEmpty)
        ? null
        : _requestEmail,
  );

  Widget _privacyToggle(String label) => WellnessAction(
    key: const ValueKey('student-privacy-details'),
    label: label,
    icon: _privacyExpanded ? Icons.expand_less : Icons.expand_more,
    onPressed: () => setState(() => _privacyExpanded = !_privacyExpanded),
  );

  Widget _buildVerification(BuildContext context) {
    final w = context.cozyColors.wellness;
    final active = _eligibility?['active'] == true;
    final approved = _application?['status'] == 'approved';
    final form = _showForm && _enabled;
    final school = form && _requestSchool;
    final code = form && !school && _challengeId != null;
    final unavailable = !_loading && !_loadFailed && !_enabled && !active;
    final plan =
        !school && !code && !unavailable && !(active && !_resubmitting);
    final emailStep = form && !school && !code;
    final title = school
        ? 'Request to add a school'
        : code
        ? 'Check your school email'
        : active && !_resubmitting
        ? 'You are verified'
        : unavailable
        ? 'Student verification unavailable'
        : 'Verify you are a student';
    return SettingsReferenceScaffold(
      appBar: AppBar(
        title: Text(school ? 'Add your school' : 'Student verification'),
        leading: BackButton(
          onPressed: _busy
              ? null
              : school
              ? () => setState(() {
                  _requestSchool = false;
                  _message = null;
                })
              : () => context.canPop()
                    ? context.pop()
                    : context.go('/wellness/packages'),
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.all(w.page),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight > 2 * w.page
                    ? constraints.maxHeight - 2 * w.page
                    : 0,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (plan) _planCard(context),
                      if (!school && !plan) ...[
                        const SizedBox(height: 24),
                        Center(
                          child: StateArt(
                            icon: active && !_resubmitting
                                ? Icons.check_rounded
                                : code
                                ? Icons.mail_outline_rounded
                                : Icons.school_outlined,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      if (!plan || form) ...[
                        if (plan) SizedBox(height: w.gap),
                        Text(
                          title,
                          textAlign: school || plan
                              ? TextAlign.start
                              : TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontSize: plan ? 20 : 24),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          school
                              ? 'Adding a school does not verify your mailbox.'
                              : code
                              ? 'Enter the six-digit code within 10 minutes.'
                              : active && !_resubmitting
                              ? 'Buy the Student plan to turn on your access.'
                              : unavailable
                              ? 'Premium features for verified students in Nigeria.'
                              : 'Enter your Nigerian school email and we will send a six-digit code.',
                          textAlign: school || plan
                              ? TextAlign.start
                              : TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      SizedBox(height: w.gap),
                      if (_message != null) ...[
                        SizedBox(height: w.contentGap),
                        _section(context, [
                          Semantics(liveRegion: true, child: Text(_message!)),
                        ], tinted: true),
                      ],
                      if (_loading) const Text('Loading your application...'),
                      if (_loadFailed)
                        AppButton(text: 'Try again', onPressed: _load),
                      if (_application != null || active)
                        _section(context, [
                          _heading(
                            context,
                            active
                                ? 'Student eligibility active'
                                : 'Application: ${_status(_application?['status'])}',
                          ),
                          if (_application != null && active)
                            Text(
                              'Application: ${_status(_application?['status'])}',
                            ),
                          if ((_application?['review_note']
                                      ?.toString()
                                      .trim() ??
                                  '')
                              .isNotEmpty)
                            Text(_application!['review_note'].toString()),
                          if (_application?['eligible_until'] != null)
                            Text(
                              'Eligible until: ${_date(_application?['eligible_until'])}',
                            ),
                          if (active)
                            Text(
                              'Current eligibility ends: ${_date(_eligibility?['expires_at'])}',
                            ),
                          if (_eligibility?['renewal_reminder'] == true)
                            const Text(
                              'Renew your Student eligibility now. Your already-paid subscription period is preserved.',
                            ),
                          if (_application?['status'] == 'pending') ...[
                            const Text(
                              'Your application is awaiting review and cannot be edited.',
                            ),
                            const SizedBox(height: 12),
                            WellnessAction(
                              label: 'Refresh application status',
                              onPressed: _busy || _loading ? null : _load,
                            ),
                          ],
                          if (active || approved) ...[
                            const Text(
                              'Eligibility does not activate a paid plan. Complete a separate store purchase for paid access.',
                            ),
                            _plansAction(),
                          ],
                        ]),
                      if (unavailable)
                        _section(context, [
                          const Text(
                            'You can choose another plan while Student verification is unavailable.',
                          ),
                          AppButton(
                            text: 'Choose another plan',
                            role: AppButtonRole.secondary,
                            onPressed: () => context.push('/wellness/packages'),
                          ),
                        ]),
                      // Only for someone who has applied before: a new applicant already
                      // has the email form below.
                      if (_enabled &&
                          _application != null &&
                          _canReapply &&
                          !_resubmitting)
                        _section(context, [
                          AppButton(
                            text: approved
                                ? 'Renew student eligibility'
                                : 'Verify school email',
                            role: approved
                                ? AppButtonRole.secondary
                                : AppButtonRole.primary,
                            onPressed: !_enabled || _busy
                                ? null
                                : () => setState(() {
                                    _resubmitting = true;
                                    _message = null;
                                  }),
                          ),
                          if (_enabled)
                            AppButton(
                              text: 'Choose another plan',
                              role: AppButtonRole.tertiary,
                              onPressed: () =>
                                  context.push('/wellness/packages'),
                            ),
                        ]),
                      if (form && !code) ...[
                        AuthTextField(
                          key: const ValueKey('student-school-email'),
                          controller: _email,
                          enabled: !_busy,
                          label: 'School email',
                          labelInside: true,
                          hint: 'you@school.edu.ng',
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                        ),
                        SizedBox(height: w.contentGap),
                      ],
                      if (school) ...[
                        AuthTextField(
                          key: const ValueKey('student-school-institution'),
                          controller: _institution,
                          enabled: !_busy,
                          label: 'Institution name',
                          labelInside: true,
                          hint: 'Enter the institution name',
                        ),
                        SizedBox(height: w.contentGap),
                        AuthTextField(
                          key: const ValueKey('student-school-website'),
                          controller: _website,
                          enabled: !_busy,
                          label: 'Official school website',
                          labelInside: true,
                          hint: 'https://school.example',
                          keyboardType: TextInputType.url,
                        ),
                        SizedBox(height: w.contentGap),
                        AppButton(
                          key: const ValueKey('student-school-request-submit'),
                          text: 'Submit school request',
                          onPressed: _busy ? null : _submitSchool,
                        ),
                      ] else if (code) ...[
                        AuthOtpInput(
                          key: const ValueKey('student-email-code'),
                          controller: _confirmation,
                          enabled: !_busy,
                        ),
                        SizedBox(height: w.contentGap),
                        AppButton(
                          key: const ValueKey('student-email-confirm'),
                          text: 'Verify',
                          isLoading: _busy,
                          onPressed: _busy ? null : _confirmEmail,
                        ),
                        SizedBox(height: w.small),
                        _sendCode(code: true),
                        SizedBox(height: w.small),
                        AppButton(
                          text: 'Change school email',
                          role: AppButtonRole.tertiary,
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _challengeId = null;
                                  _message = null;
                                  _confirmation.clear();
                                }),
                        ),
                      ],
                      if (_schoolRequests.isNotEmpty)
                        _section(context, [
                          _heading(context, 'School requests'),
                          for (final request in _schoolRequests)
                            Text(
                              'School request: ${request['institution']} - ${_status(request['status'])}',
                            ),
                        ]),
                      if (!emailStep) ...[
                        SizedBox(height: w.gap),
                        _section(context, [
                          _heading(context, 'Eligibility and privacy'),
                          _privacyText().first,
                          _privacyToggle(
                            _privacyExpanded
                                ? 'Hide verification and privacy details'
                                : 'How verification and privacy work',
                          ),
                          if (_privacyExpanded) _privacyText()[1],
                          _privacyText().last,
                        ]),
                      ],
                    ],
                  ),
                  if (emailStep)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: w.gap),
                        _sendCode(code: false),
                        SizedBox(height: w.small),
                        AppButton(
                          key: const ValueKey('student-school-request-toggle'),
                          text: 'My school is not listed',
                          role: AppButtonRole.tertiary,
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                  _requestSchool = true;
                                  _message = null;
                                }),
                        ),
                        Text(
                          'Your school email stays private.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        _privacyToggle(
                          _privacyExpanded ? 'Hide details' : 'How it works',
                        ),
                        if (_privacyExpanded)
                          for (final text in _privacyText())
                            Padding(
                              padding: EdgeInsets.only(bottom: w.contentGap),
                              child: text,
                            ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
