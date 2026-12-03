import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/contact.dart';
import '../../core/i18n/locale.dart';
import '../../core/theme.dart';
import '../../shell/app_shell.dart';
import '../../widgets/footer.dart';
import '../../widgets/loader.dart';
import '../../widgets/pressable.dart';

/// "Write to me" (website: components/contact/contact-view.tsx, /contact).
/// Phone layout: heading, the three promises, then the form card. An empty
/// name is signed "Случаен потребител", and the form shows that live.

const _categoryIcons = {
  ContactCategory.broken: LucideIcons.circleAlert,
  ContactCategory.complaint: LucideIcons.thumbsDown,
  ContactCategory.idea: LucideIcons.sparkles,
  ContactCategory.other: LucideIcons.messageCircle,
};

const _promiseIcons = [LucideIcons.lock, LucideIcons.shieldCheck, LucideIcons.user];

class _Copy {
  const _Copy({
    required this.eyebrow,
    required this.title,
    required this.lead,
    required this.promises,
    required this.categoryLabel,
    required this.categories,
    required this.nameLabel,
    required this.namePlaceholder,
    required this.signedAs,
    required this.anonymous,
    required this.emailLabel,
    required this.emailPlaceholder,
    required this.emailHint,
    required this.messageLabel,
    required this.messagePlaceholder,
    required this.optional,
    required this.privacyNote,
    required this.send,
    required this.sending,
    required this.sentTitle,
    required this.sentBody,
    required this.sentBodyReply,
    required this.another,
    required this.home,
    required this.errors,
  });

  final String eyebrow, title, lead, categoryLabel, nameLabel, namePlaceholder, signedAs, anonymous;
  final String emailLabel, emailPlaceholder, emailHint, messageLabel, optional, privacyNote, send, sending;
  final String sentTitle, sentBody, sentBodyReply, another, home;
  final List<(String, String)> promises;
  final Map<ContactCategory, String> categories, messagePlaceholder;
  final Map<String, String> errors;
}

final _copy = {
  AppLocale.bg: const _Copy(
    eyebrow: 'ПИШИ МИ',
    title: 'Нещо не е наред? Кажи ми.',
    lead: 'Не работи плейър, не можеш да направиш нещо, имаш оплакване или идея — пиши ми тук и ще го оправя.',
    promises: [
      ('Поверително', 'Съобщението ти не се публикува никъде и не се споделя с никого.'),
      ('Чета го само аз', 'Отива директно при създателя на AuroraFlix — няма екип, няма бот.'),
      ('Без акаунт', 'Не е нужна регистрация. Името и имейлът са по желание.'),
    ],
    categoryLabel: 'За какво става дума?',
    categories: {
      ContactCategory.broken: 'Нещо не работи',
      ContactCategory.complaint: 'Оплакване',
      ContactCategory.idea: 'Идея',
      ContactCategory.other: 'Друго',
    },
    nameLabel: 'Име',
    namePlaceholder: 'Как да те наричам?',
    signedAs: 'Ще бъде подписано като',
    anonymous: 'Случаен потребител',
    emailLabel: 'Имейл за отговор',
    emailPlaceholder: 'ime@primer.bg',
    emailHint: 'Само ако искаш да ти отговоря. Виждам го само аз.',
    messageLabel: 'Съобщение',
    messagePlaceholder: {
      ContactCategory.broken: 'Какво не работи? На кой филм/сериал и какво се случва?',
      ContactCategory.complaint: 'Какво не ти харесва?',
      ContactCategory.idea: 'Какво би искал да има в AuroraFlix?',
      ContactCategory.other: 'Пиши каквото искаш…',
    },
    optional: 'по желание',
    privacyNote: 'Съобщението е поверително — вижда го само създателят на сайта.',
    send: 'Изпрати',
    sending: 'Изпращам…',
    sentTitle: 'Получих го. Благодаря!',
    sentBody: 'Съобщението ти стигна до мен. Ще го прочета и ще оправя каквото мога.',
    sentBodyReply: 'Съобщението ти стигна до мен. Ще ти отговоря на имейла, който остави.',
    another: 'Напиши още едно',
    home: 'Към началото',
    errors: {
      'message_short': 'Напиши поне ${ContactLimits.messageMin} знака, за да разбера за какво става дума.',
      'message_long': 'Съобщението е твърде дълго (най-много ${ContactLimits.messageMax} знака).',
      'name_long': 'Името е твърде дълго (най-много ${ContactLimits.name} знака).',
      'email_invalid': 'Този имейл не изглежда правилен. Провери го или остави полето празно.',
      'category_invalid': 'Избери за какво става дума.',
      'bad_request': 'Нещо се обърка. Опитай пак.',
      'limited': 'Изпрати много съобщения за кратко. Опитай пак след малко.',
      'unavailable': 'В момента не мога да получа съобщението. Опитай пак след няколко минути.',
      'network': 'Няма връзка. Провери интернета и опитай пак.',
    },
  ),
  AppLocale.en: const _Copy(
    eyebrow: 'WRITE TO ME',
    title: 'Something wrong? Tell me.',
    lead: "A player doesn't work, you can't do something, you have a complaint or an idea — write here and I'll fix it.",
    promises: [
      ('Private', 'Your message is never published or shared with anyone.'),
      ('Only I read it', 'It goes straight to the creator of AuroraFlix — no team, no bot.'),
      ('No account needed', 'No sign-up. Name and e-mail are optional.'),
    ],
    categoryLabel: 'What is it about?',
    categories: {
      ContactCategory.broken: "Something's broken",
      ContactCategory.complaint: 'Complaint',
      ContactCategory.idea: 'Idea',
      ContactCategory.other: 'Other',
    },
    nameLabel: 'Name',
    namePlaceholder: 'What should I call you?',
    signedAs: 'It will be signed as',
    anonymous: 'Random user',
    emailLabel: 'Reply e-mail',
    emailPlaceholder: 'name@example.com',
    emailHint: 'Only if you want a reply. Only I can see it.',
    messageLabel: 'Message',
    messagePlaceholder: {
      ContactCategory.broken: "What doesn't work? Which movie/series and what happens?",
      ContactCategory.complaint: "What don't you like?",
      ContactCategory.idea: 'What would you like to see on AuroraFlix?',
      ContactCategory.other: 'Write anything…',
    },
    optional: 'optional',
    privacyNote: "Your message is private — only the site's creator sees it.",
    send: 'Send',
    sending: 'Sending…',
    sentTitle: 'Got it. Thank you!',
    sentBody: "Your message reached me. I'll read it and fix what I can.",
    sentBodyReply: "Your message reached me. I'll reply to the e-mail you left.",
    another: 'Write another one',
    home: 'Back home',
    errors: {
      'message_short': "Write at least ${ContactLimits.messageMin} characters so I understand what it's about.",
      'message_long': 'The message is too long (at most ${ContactLimits.messageMax} characters).',
      'name_long': 'The name is too long (at most ${ContactLimits.name} characters).',
      'email_invalid': "That e-mail doesn't look right. Check it or leave the field empty.",
      'category_invalid': "Choose what it's about.",
      'bad_request': 'Something went wrong. Try again.',
      'limited': 'You sent a lot of messages in a short time. Try again a bit later.',
      'unavailable': "I can't receive messages right now. Try again in a few minutes.",
      'network': 'No connection. Check your internet and try again.',
    },
  ),
};

class ContactScreen extends ConsumerStatefulWidget {
  const ContactScreen({super.key});

  @override
  ConsumerState<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends ConsumerState<ContactScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _message = TextEditingController();
  final _messageFocus = FocusNode();
  var _category = ContactCategory.broken;
  var _startedAt = DateTime.now().millisecondsSinceEpoch;
  var _sending = false;
  String? _error;
  bool? _sentWithReply;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _message.dispose();
    _messageFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending) return;
    final invalid = validateContact(email: _email.text, message: _message.text);
    if (invalid != null) {
      setState(() => _error = invalid);
      if (invalid.startsWith('message')) _messageFocus.requestFocus();
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    final token = await ref.read(authProvider.notifier).getToken().catchError((_) => null);
    final result = await sendContact(
      category: _category,
      name: _name.text,
      email: _email.text,
      message: _message.text,
      startedAt: _startedAt,
      locale: ref.read(localeProvider).name,
      token: token,
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      switch (result) {
        case ContactSent():
          _sentWithReply = _email.text.trim().isNotEmpty;
        case ContactFailed(:final error):
          _error = error;
      }
    });
  }

  void _reset() => setState(() {
    _message.clear();
    _sentWithReply = null;
    _error = null;
    _startedAt = DateTime.now().millisecondsSinceEpoch;
  });

  @override
  Widget build(BuildContext context) {
    final copy = _copy[ref.watch(localeProvider)]!;
    return ListView(
      padding: shellContentPadding(context),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.fg(0.06),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.fg(0.15)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.mail, size: 14, color: AppColors.fg(0.7)),
                      const SizedBox(width: 8),
                      Text(
                        copy.eyebrow,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.8, color: AppColors.fg(0.7)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(copy.title, style: const TextStyle(fontSize: 30, height: 1.2, fontWeight: FontWeight.w700, letterSpacing: -0.6)),
              const SizedBox(height: 16),
              Text(copy.lead, style: TextStyle(fontSize: 16, height: 1.6, color: AppColors.fg(0.65))),
              const SizedBox(height: 32),
              for (final (i, (title, body)) in copy.promises.indexed) ...[
                _Promise(icon: _promiseIcons[i], title: title, body: body),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 28),
              _card(copy),
            ],
          ),
        ),
        const SiteFooter(),
      ],
    );
  }

  Widget _card(_Copy copy) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.fg(0.045),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.fg(0.12)),
      boxShadow: [BoxShadow(color: AppColors.sky.withValues(alpha: 0.25), blurRadius: 80, spreadRadius: -30, offset: const Offset(0, 30))],
    ),
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: auroraEase,
      child: _sentWithReply != null ? _sent(copy, _sentWithReply!) : _form(copy),
    ),
  );

  Widget _sent(_Copy copy, bool withReply) => Padding(
    key: const ValueKey('sent'),
    padding: const EdgeInsets.symmetric(vertical: 48),
    child: Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.4, end: 1),
          duration: const Duration(milliseconds: 550),
          curve: Curves.elasticOut,
          builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.6), blurRadius: 60, spreadRadius: -10)],
            ),
            child: const Icon(LucideIcons.check, size: 38, color: AppColors.onWhite),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          copy.sentTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text(
          withReply ? copy.sentBodyReply : copy.sentBody,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.6, color: AppColors.fg(0.65)),
        ),
        const SizedBox(height: 32),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            _Pill(label: copy.another, onTap: _reset, filled: false),
            _Pill(label: copy.home, onTap: () => context.go('/'), filled: true),
          ],
        ),
      ],
    ),
  );

  Widget _form(_Copy copy) {
    final signature = _name.text.trim().isEmpty ? copy.anonymous : _name.text.trim();
    final count = _message.text.length;
    final messageInvalid = _error == 'message_short' || _error == 'message_long';
    return Column(
      key: const ValueKey('form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          copy.categoryLabel,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.fg(0.85)),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 2.4,
          children: [
            for (final category in ContactCategory.values)
              _CategoryChip(
                icon: _categoryIcons[category]!,
                label: copy.categories[category]!,
                active: category == _category,
                onTap: () => setState(() => _category = category),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _label(copy.nameLabel, copy.optional),
        _Input(controller: _name, hint: copy.namePlaceholder, maxLength: ContactLimits.name, onChanged: () => setState(() {}), autofill: AutofillHints.name),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            children: [
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Icon(LucideIcons.user, size: 12, color: AppColors.fg(0.5)),
                ),
              ),
              TextSpan(text: '${copy.signedAs} '),
              TextSpan(
                text: '„$signature“',
                style: TextStyle(fontWeight: FontWeight.w600, color: _name.text.trim().isEmpty ? const Color(0xFF7DD3FC) : AppColors.fg(0.85)),
              ),
            ],
          ),
          style: TextStyle(fontSize: 12, height: 1.6, color: AppColors.fg(0.5)),
        ),
        const SizedBox(height: 20),
        _label(copy.emailLabel, copy.optional),
        _Input(
          controller: _email,
          hint: copy.emailPlaceholder,
          maxLength: ContactLimits.email,
          keyboard: TextInputType.emailAddress,
          invalid: _error == 'email_invalid',
          onChanged: () => setState(() {}),
          autofill: AutofillHints.email,
        ),
        const SizedBox(height: 8),
        Text(copy.emailHint, style: TextStyle(fontSize: 12, height: 1.5, color: AppColors.fg(0.5))),
        const SizedBox(height: 20),
        _label(copy.messageLabel, null),
        Stack(
          children: [
            _Input(
              controller: _message,
              focusNode: _messageFocus,
              hint: copy.messagePlaceholder[_category]!,
              maxLength: ContactLimits.messageMax,
              minLines: 6,
              invalid: messageInvalid,
              onChanged: () => setState(() {
                if (_error != null) _error = null;
              }),
            ),
            Positioned(
              right: 16,
              bottom: 10,
              child: Text(
                '$count/${ContactLimits.messageMax}',
                style: TextStyle(
                  fontSize: 11,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: count > ContactLimits.messageMax * 0.9 ? AppColors.amber : AppColors.fg(0.35),
                ),
              ),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF87171).withValues(alpha: 0.3)),
            ),
            child: Text(copy.errors[_error] ?? copy.errors['unavailable']!, style: const TextStyle(fontSize: 14, height: 1.5, color: Color(0xFFFECACA))),
          ),
        ],
        const SizedBox(height: 24),
        Pressable(
          onTap: _sending ? null : _submit,
          pressedScale: 0.98,
          child: Opacity(
            opacity: _sending ? 0.6 : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.55), blurRadius: 30, spreadRadius: -10, offset: const Offset(0, 10))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _sending ? const Spinner(size: 16, color: AppColors.onWhite) : const Icon(LucideIcons.send, size: 16, color: AppColors.onWhite),
                  const SizedBox(width: 8),
                  Text(
                    _sending ? copy.sending : copy.send,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.onWhite),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(LucideIcons.lock, size: 13, color: AppColors.fg(0.5)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(copy.privacyNote, style: TextStyle(fontSize: 12, height: 1.4, color: AppColors.fg(0.5))),
            ),
          ],
        ),
      ],
    );
  }

  Widget _label(String text, String? optional) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text.rich(
      TextSpan(
        text: text,
        children: [
          if (optional != null)
            TextSpan(
              text: '  ($optional)',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.fg(0.4)),
            ),
        ],
      ),
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.fg(0.85)),
    ),
  );
}

class _Promise extends StatelessWidget {
  const _Promise({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.fg(0.04),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.fg(0.1)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: AppColors.fg(0.08), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 18, color: AppColors.foreground),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(body, style: TextStyle(fontSize: 14, height: 1.5, color: AppColors.fg(0.6))),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.icon, required this.label, required this.active, required this.onTap});

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: active,
    inMutuallyExclusiveGroup: true,
    child: Pressable(
      onTap: onTap,
      pressedScale: 0.96,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: active ? Colors.white : AppColors.fg(0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: active ? Colors.white : AppColors.fg(0.12)),
          boxShadow: active ? [BoxShadow(color: Colors.white.withValues(alpha: 0.5), blurRadius: 30, spreadRadius: -10, offset: const Offset(0, 10))] : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: active ? 1.1 : 1,
              duration: const Duration(milliseconds: 200),
              child: Icon(icon, size: 20, color: active ? AppColors.onWhite : AppColors.fg(0.7)),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? AppColors.onWhite : AppColors.fg(0.7)),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Input extends StatelessWidget {
  const _Input({
    required this.controller,
    required this.hint,
    required this.maxLength,
    required this.onChanged,
    this.focusNode,
    this.keyboard,
    this.minLines,
    this.invalid = false,
    this.autofill,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final int maxLength;
  final VoidCallback onChanged;
  final TextInputType? keyboard;
  final int? minLines;
  final bool invalid;
  final String? autofill;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color),
    );
    final multiline = minLines != null;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      onChanged: (_) => onChanged(),
      keyboardType: multiline ? TextInputType.multiline : keyboard,
      minLines: minLines,
      maxLines: multiline ? 14 : 1,
      inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
      autofillHints: autofill == null ? null : [autofill!],
      cursorColor: Colors.white,
      style: const TextStyle(fontSize: 14, height: 1.6),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.fg(0.3)),
        hintMaxLines: 3,
        filled: true,
        fillColor: Colors.black.withValues(alpha: 0.4),
        contentPadding: EdgeInsets.fromLTRB(16, 12, 16, multiline ? 32 : 12),
        enabledBorder: border(invalid ? const Color(0xFFF87171).withValues(alpha: 0.6) : AppColors.fg(0.12)),
        focusedBorder: border(invalid ? const Color(0xFFF87171).withValues(alpha: 0.6) : Colors.white.withValues(alpha: 0.6)),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.onTap, required this.filled});

  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: filled ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: filled ? Colors.white : AppColors.fg(0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: filled ? AppColors.onWhite : AppColors.foreground),
      ),
    ),
  );
}
