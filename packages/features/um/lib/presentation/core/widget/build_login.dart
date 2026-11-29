// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:design_system/theme/radius.dart';
import 'package:design_system/theme/spacing.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

// Project imports:
import 'package:um/domain/entities/auth/param.dart';
import 'package:um/domain/entities/auth/passkey.dart';
import 'package:um/domain/entities/auth/system.dart';
import 'package:um/hooks/use_app_config.dart';
import 'package:um/hooks/use_login.dart';
import 'package:um/hooks/use_login_with_passkey.dart';

const double _logoSize = 56;

/// Single-column sign-in: a small brand mark, a heading, two fields and one
/// primary action, centred in a narrow column so the form reads the same on a
/// phone and on a wide monitor.
HookBuilder buildLogin(Function(System) onSuccess) {
  return HookBuilder(builder: (context) {
    final usernameController = useTextEditingController();
    final passwordController = useTextEditingController();

    final usernameNode = useFocusNode();
    final passwordNode = useFocusNode();

    final obscure = useState(true);
    final config = useAppConfig();
    final login = useLogin(context, onSuccess: onSuccess);
    final passkeysSupported = usePasskeysSupported();
    final loginWithPasskey = useLoginWithPasskey(context, onSuccess: onSuccess);

    final textTheme = Theme.of(context).textTheme;

    void submit() {
      FocusScope.of(context).unfocus();
      login(LoginParam(
        username: usernameController.text.trim(),
        password: passwordController.text,
        system: config.system,
      ));
    }

    // The username typed, if any, must own the passkey (um-api ADR-0010).
    void submitPasskey() {
      FocusScope.of(context).unfocus();
      loginWithPasskey(PasskeyLoginParam(
        system: config.system,
        typedUsername: usernameController.text,
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: SizedBox(
            width: _logoSize,
            height: _logoSize,
            child: Image(
              image: AssetImage(config.logo),
              // A missing brand asset should not leave a hole above the
              // heading; collapse to nothing instead.
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'ยินดีต้อนรับ',
          textAlign: TextAlign.center,
          style: textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'เข้าสู่ระบบเพื่อใช้งาน ${config.system}',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall
              ?.copyWith(color: AppColors.of(context).textSecondary),
        ),
        const SizedBox(height: AppSpacing.xl),
        _LoginField(
          controller: usernameController,
          focusNode: usernameNode,
          label: 'ชื่อผู้ใช้',
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username],
          onSubmitted: (_) => passwordNode.requestFocus(),
        ),
        const SizedBox(height: AppSpacing.md),
        _LoginField(
          controller: passwordController,
          focusNode: passwordNode,
          label: 'รหัสผ่าน',
          obscureText: obscure.value,
          keyboardType: TextInputType.visiblePassword,
          // Enter on the last field signs in rather than moving focus nowhere.
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onSubmitted: (_) => submit(),
          suffixIcon: IconButton(
            icon: Icon(
              obscure.value ? Icons.visibility_off : Icons.visibility,
              size: 20,
            ),
            color: AppColors.of(context).textSecondary,
            tooltip: obscure.value ? 'แสดงรหัสผ่าน' : 'ซ่อนรหัสผ่าน',
            onPressed: () => obscure.value = !obscure.value,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          key: const Key("login"),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.button),
            ),
          ),
          onPressed: submit,
          child: const Text(
            'เข้าสู่ระบบ',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        if (passkeysSupported) ...[
          const SizedBox(height: AppSpacing.lg),
          Row(children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text('หรือ',
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.of(context).textSecondary)),
            ),
            const Expanded(child: Divider()),
          ]),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            key: const Key("login-passkey"),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
            ),
            onPressed: submitPasskey,
            icon: const Icon(Icons.key, size: 20),
            label: const Text(
              'เข้าสู่ระบบด้วย passkey',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        Text(
          'หากเข้าใช้งานไม่ได้ กรุณาติดต่อผู้ดูแลระบบ',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.of(context).textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  });
}

class _LoginField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final bool obscureText;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final List<String> autofillHints;
  final ValueChanged<String> onSubmitted;
  final Widget? suffixIcon;

  const _LoginField({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.keyboardType,
    required this.textInputAction,
    required this.autofillHints,
    required this.onSubmitted,
    this.obscureText = false,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      onSubmitted: onSubmitted,
      cursorColor: Theme.of(context).colorScheme.primary,
      decoration: appFieldDecoration(context, label: label, suffix: suffixIcon),
    );
  }
}
