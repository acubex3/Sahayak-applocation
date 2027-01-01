import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/l10n/l10n.dart';
import '../../core/services/media_service.dart';
import '../../core/services/permission_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'raju_mascot.dart';

class RajuMessage {
  const RajuMessage({
    required this.text,
    required this.isUser,
    this.imageBytes,
    this.actionLabel,
    this.actionRoute,
  });

  final String text;
  final bool isUser;
  final Uint8List? imageBytes;
  final String? actionLabel;
  final String? actionRoute;
}

class RajuScreen extends ConsumerStatefulWidget {
  const RajuScreen({super.key});

  @override
  ConsumerState<RajuScreen> createState() => _RajuScreenState();
}

class _RajuScreenState extends ConsumerState<RajuScreen>
    with TickerProviderStateMixin {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final AnimationController _idleController;
  late final AnimationController _blinkController;
  late final AnimationController _danceController;
  Timer? _inactivityTimer;
  Timer? _gestureTimer;
  bool _avatarWaving = true;
  bool _avatarSmiling = false;
  bool _avatarSpeaking = false;
  bool _avatarSleeping = false;
  bool _avatarDancing = false;
  bool _listening = false;
  final _messages = <RajuMessage>[
    const RajuMessage(
      text:
          'Hi, I am Raju. Tell me about the problem, or add a photo. I can suggest a safer solution and the right Sahayak.',
      isUser: false,
    ),
  ];
  final _aiHistory = <Map<String, String>>[];
  XFile? _attachment;
  bool _attachmentIsVideo = false;
  String? _categoryId;
  String? _lastHouseholdTopic;
  String? _accountActionRoute;
  String? _accountActionLabel;
  bool _thinking = false;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _blinkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
    _danceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _gestureTimer = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) setState(() => _avatarWaving = false);
    });
    _resetInactivityTimer();
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    _gestureTimer?.cancel();
    _idleController.dispose();
    _blinkController.dispose();
    _danceController.dispose();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(const Duration(seconds: 60), () {
      if (mounted && !_thinking) {
        setState(() => _avatarSleeping = true);
      }
    });
  }

  void _wakeRaju() {
    if (_avatarSleeping) {
      setState(() => _avatarSleeping = false);
    }
    _resetInactivityTimer();
  }

  void _showAvatarGesture({
    bool wave = false,
    bool smile = false,
    bool speaking = false,
  }) {
    _gestureTimer?.cancel();
    _danceController.stop();
    setState(() {
      _avatarWaving = wave;
      _avatarSmiling = smile;
      _avatarSpeaking = speaking;
      _avatarDancing = false;
    });
    if (wave || smile || speaking) {
      _gestureTimer = Timer(const Duration(milliseconds: 1100), () {
        if (mounted) {
          setState(() {
            _avatarWaving = false;
            _avatarSmiling = false;
            _avatarSpeaking = false;
          });
        }
      });
    }
  }

  void _danceRaju() {
    if (_avatarDancing) return;
    _gestureTimer?.cancel();
    setState(() {
      _avatarSleeping = false;
      _avatarWaving = false;
      _avatarSmiling = false;
      _avatarSpeaking = false;
      _avatarDancing = true;
    });
    _resetInactivityTimer();
    _danceController.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      setState(() {
        _avatarDancing = false;
        _avatarSmiling = true;
      });
      _gestureTimer = Timer(const Duration(milliseconds: 1100), () {
        if (mounted) setState(() => _avatarSmiling = false);
      });
    });
  }

  Future<void> _pick({required ImageSource source, required bool video}) async {
    if (video && source == ImageSource.camera) {
      final allowed = await PermissionService.ensure(
        context,
        AppPermission.camera,
      );
      if (!allowed) {
        return;
      }
    }
    if (!mounted) {
      return;
    }
    try {
      final file = video
          ? await ImagePicker().pickVideo(source: source)
          : await MediaService.pickImage(context, source);
      if (file != null && mounted) {
        setState(() {
          _attachment = file;
          _attachmentIsVideo = video;
        });
      }
    } on Exception catch (error) {
      if (mounted) {
        showToast(context, 'Could not open the media picker: $error');
      }
    }
  }

  Future<void> _usePrompt(String prompt) async {
    _controller.text = prompt;
    await _send();
  }

  Future<void> _send() async {
    if (_thinking) return;
    final text = _controller.text.trim();
    if (text.isEmpty && _attachment == null) return;
    _wakeRaju();
    final userText = text.isEmpty
        ? _attachmentIsVideo
              ? 'I attached a video.'
              : 'I attached a photo.'
        : text;
    final imageAttachment = _attachment != null && !_attachmentIsVideo
        ? _attachment
        : null;
    Uint8List? imageBytes;
    if (imageAttachment != null) {
      try {
        imageBytes = await imageAttachment.readAsBytes();
      } on Exception catch (error) {
        if (mounted) {
          showToast(context, 'Could not load attached image: $error');
        }
        return;
      }
      if (!mounted) return;
    }
    _accountActionRoute = null;
    _accountActionLabel = null;
    setState(() {
      _messages.add(
        RajuMessage(text: userText, isUser: true, imageBytes: imageBytes),
      );
      _controller.clear();
      _listening = false;
      _thinking = true;
    });
    await _scrollToLatest();

    final navigation = _navigationIntent(userText);
    final householdTopic = _householdTopicFor(userText);
    final contextualFollowUp = _isContextualFollowUp(userText);
    if (householdTopic != null) {
      _lastHouseholdTopic = householdTopic;
    } else if (!contextualFollowUp) {
      _lastHouseholdTopic = null;
    }
    final analysisText = householdTopic != null
        ? _promptForHouseholdTopic(householdTopic)
        : contextualFollowUp && _lastHouseholdTopic != null
        ? _promptForHouseholdTopic(_lastHouseholdTopic!)
        : userText;
    final localResult = _analyse(analysisText);
    final isSafetyCritical = _isSafetyCritical(userText);
    final shouldAskAi =
        !contextualFollowUp &&
        !isSafetyCritical &&
        (_isGreetingOrSmallTalk(userText) ||
            imageAttachment != null ||
            householdTopic != null ||
            localResult.answer.startsWith(
              'Please describe which part is affected',
            ));
    final isOutOfScope =
        !contextualFollowUp &&
        navigation == null &&
        householdTopic == null &&
        imageAttachment == null &&
        !_isGreetingOrSmallTalk(userText) &&
        _isOutOfScopeQuestion(userText) &&
        localResult.answer.startsWith('Please describe which part is affected');
    ({String answer, String? categoryId}) result;
    String? aiFailureAnswer;
    try {
      final accountAnswer = await _liveAccountAnswer(userText);
      if (accountAnswer != null) {
        result = (answer: accountAnswer, categoryId: null);
      } else if (navigation != null) {
        result = (answer: _navigationAnswer(navigation), categoryId: null);
      } else if (_attachment != null && _attachmentIsVideo) {
        result = (
          answer:
              'Raju can analyze photos, but not videos yet. Please describe what happens in the video.',
          categoryId: null,
        );
      } else if (isOutOfScope) {
        result = (answer: _outOfScopeAnswer(), categoryId: null);
      } else if (shouldAskAi) {
        try {
          result = (
            answer: await _askRajuAi(
              text.isEmpty
                  ? 'Please describe what is shown in this photo and suggest a safe next step.'
                  : text,
              image: imageAttachment,
              history: _aiHistory,
            ),
            categoryId: localResult.categoryId,
          );
        } on AppException catch (error) {
          final failureAnswer = _isGreetingOrSmallTalk(userText)
              ? localResult.answer
              : _aiUnavailableAnswer(userText, localResult.answer, error);
          if (!_isGreetingOrSmallTalk(userText)) {
            aiFailureAnswer = failureAnswer;
          }
          result = (answer: failureAnswer, categoryId: localResult.categoryId);
        }
      } else {
        result = localResult;
      }
    } on AppException catch (error) {
      result = (
        answer: _prefersHindi(userText)
            ? 'Maaf kijiye, account data abhi load nahi ho paya. Kripya phir se koshish karein.'
            : 'I could not load that account information securely. ${error.message}',
        categoryId: null,
      );
    } on FormatException catch (error) {
      debugPrint('Raju received an invalid account-data response: $error');
      result = (
        answer: _prefersHindi(userText)
            ? 'Account data abhi padh nahi pa raha hoon. Kripya baad mein koshish karein.'
            : 'I could not read that account information right now. Please try again later.',
        categoryId: null,
      );
    } on TypeError catch (error) {
      debugPrint('Raju received an unexpected account-data shape: $error');
      result = (
        answer: _prefersHindi(userText)
            ? 'Account data abhi padh nahi pa raha hoon. Kripya baad mein koshish karein.'
            : 'I could not read that account information right now. Please try again later.',
        categoryId: null,
      );
    } on Exception catch (error) {
      debugPrint('Raju could not complete the request: $error');
      result = (
        answer: _prefersHindi(userText)
            ? 'Maaf kijiye, jawab abhi taiyar nahi ho paya. Kripya phir se koshish karein.'
            : 'Sorry, I could not prepare an answer just now. Please try again.',
        categoryId: null,
      );
    }
    if (!mounted) return;
    final followUpBooking =
        _categoryId != null &&
        RegExp(
          r'\b(book|booking|tomorrow|morning|evening)\b',
          caseSensitive: false,
        ).hasMatch(userText);
    final categoryId =
        result.categoryId ?? (followUpBooking ? _categoryId : null);
    final actionRoute =
        navigation?.route ??
        _accountActionRoute ??
        (categoryId == null ? null : _categoryBrowseRoute(categoryId));
    final actionLabel = navigation == null
        ? _accountActionLabel
        : _navigationActionLabel(userText, navigation);
    final browseLabel = (actionRoute == null
        ? null
        : _localizedBrowseLabel(userText));
    final responseText = aiFailureAnswer == null
        ? _answerInPreferredLanguage(
            userText,
            result.answer,
            categoryId: categoryId,
            navigation: navigation,
          )
        : _aiFailureInPreferredLanguage(
            userText,
            aiFailureAnswer,
            categoryId: categoryId,
          );
    final safeResponseText = responseText.trim().isEmpty
        ? _prefersHindi(userText)
              ? 'Maaf kijiye, jawab abhi taiyar nahi ho paya. Kripya phir se koshish karein.'
              : 'Sorry, I could not prepare an answer just now. Please try again.'
        : responseText;
    setState(() {
      _categoryId = result.categoryId ?? _categoryId;
      _messages.add(
        RajuMessage(
          text: safeResponseText,
          isUser: false,
          actionLabel: actionLabel ?? browseLabel,
          actionRoute: actionRoute,
        ),
      );
      _attachment = null;
      _attachmentIsVideo = false;
      _thinking = false;
      if (_messages.length > 17) {
        _messages.removeRange(1, _messages.length - 16);
      }
    });
    final lowerText = userText.toLowerCase();
    final isFarewell =
        lowerText == 'bye' ||
        lowerText.contains('goodbye') ||
        lowerText.contains('see you') ||
        lowerText.contains('take care') ||
        userText.contains('अलविदा');
    final isThanks =
        lowerText.contains('thank') ||
        lowerText.contains('thanks') ||
        lowerText.contains('shukriya') ||
        userText.contains('धन्यवाद');
    _showAvatarGesture(
      wave: isFarewell,
      smile: isThanks,
      speaking: !isFarewell && !isThanks,
    );
    _resetInactivityTimer();
    await _scrollToLatest();
  }

  String _outOfScopeAnswer() {
    final name = ref.read(sessionProvider).name.trim();
    final firstName = name.isEmpty || name.toLowerCase() == 'guest'
        ? null
        : name.split(RegExp(r'\s+')).first;
    final greeting = firstName == null ? 'Sorry,' : 'Sorry $firstName,';
    return '$greeting I can\'t help with that. I can help with Sahayak services, bookings, app features, or basic household issues.';
  }

  Future<String> _askRajuAi(
    String message, {
    XFile? image,
    required List<Map<String, String>> history,
  }) async {
    final body = <String, dynamic>{'message': message};
    body['languageCode'] = ref.read(languageProvider);
    if (history.isNotEmpty) {
      body['history'] = List<Map<String, String>>.of(history);
    }
    if (image != null) {
      late final List<int> bytes;
      try {
        bytes = await image.readAsBytes();
      } on FileSystemException {
        throw const ValidationException(
          'Could not read the selected photo. Please choose it again.',
        );
      }
      if (bytes.isEmpty || bytes.length > 5000000) {
        throw const ValidationException('Choose a photo smaller than 5 MB.');
      }
      final mimeType = _imageMimeType(bytes);
      if (mimeType == null) {
        throw const ValidationException('Choose a JPEG or PNG photo.');
      }
      body['imageBase64'] = base64Encode(bytes);
      body['imageMimeType'] = mimeType;
    }
    final response = await ref
        .read(apiClientProvider)
        .postWithTimeout(
          ApiEndpoints.rajuChat,
          body: body,
          timeout: const Duration(seconds: 25),
        );
    final data = response['data'];
    final answer = data is Map<String, dynamic> ? data['answer'] : null;
    if (answer is! String || answer.trim().isEmpty) {
      throw const ServerException(
        'Raju could not prepare a response. Please try again.',
      );
    }
    final trimmedAnswer = answer.trim();
    if (message.length <= 1000 && trimmedAnswer.length <= 1000) {
      history
        ..add({'role': 'user', 'content': message})
        ..add({'role': 'assistant', 'content': trimmedAnswer});
      if (history.length > 8) {
        history.removeRange(0, history.length - 8);
      }
    }
    return trimmedAnswer;
  }

  String? _imageMimeType(List<int> bytes) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a) {
      return 'image/png';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return 'image/jpeg';
    }
    return null;
  }

  bool _isSafetyCritical(String text) {
    final lower = text.toLowerCase();
    return lower.contains('gas leak') ||
        lower.contains('smell gas') ||
        lower.contains('gas smell') ||
        lower.contains('electric shock') ||
        lower.contains('someone got shocked') ||
        text.contains('गैस लीक') ||
        text.contains('बिजली का झटका');
  }

  bool _isOutOfScopeQuestion(String text) {
    final lower = text.toLowerCase();
    final asksForExternalRecommendation =
        RegExp(r'\b(suggest|recommend|recommendation)\b').hasMatch(lower) &&
        RegExp(
          r'\b(app|application|software|movie|film|song|music|game|website|restaurant|product)\b',
        ).hasMatch(lower);
    if (asksForExternalRecommendation) return true;
    return !RegExp(
      r'\b(sahayak|booking|book|service|profile|account|home|house|household|repair|fix|broken|leak|issue|problem|appliance|electric|plumb|clean|paint|project)\b',
    ).hasMatch(lower);
  }

  bool _isGreetingOrSmallTalk(String text) {
    final lower = text.toLowerCase().trim().replaceAll(RegExp(r'[!.?,]+$'), '');
    return RegExp(
          r'^(hi|hello|hey|namaste|namaskar|good morning|good afternoon|good evening|good night|how are you|kaise ho|thanks?|thank you|shukriya|dhanyavaad|bye|goodbye|see you|take care|who are you|what can you do|tell me about yourself|nice to meet you)$',
        ).hasMatch(lower) ||
        text.contains('नमस्ते') ||
        text.contains('नमस्कार') ||
        text.contains('कैसे हो') ||
        text.contains('कैसी हो') ||
        text.contains('धन्यवाद') ||
        text.contains('अलविदा');
  }

  String _aiUnavailableAnswer(
    String userText,
    String localAnswer,
    AppException error,
  ) {
    final unavailable = _prefersHindi(userText)
        ? 'Raju AI abhi uplabdh nahi hai. Kripya thodi der baad koshish karein.'
        : 'Raju AI is unavailable right now. Please try again later.';
    if (error is AuthException) {
      return _prefersHindi(userText)
          ? 'Raju AI istemal karne ke liye kripya sign in karein.'
          : 'Please sign in to use Raju AI.';
    }
    if (error is ValidationException) return error.message;
    if (localAnswer.startsWith('Please describe which part is affected')) {
      return unavailable;
    }
    return '$unavailable\n\n$localAnswer';
  }

  String _aiFailureInPreferredLanguage(
    String userText,
    String answer, {
    required String? categoryId,
  }) {
    if (!_prefersHindi(userText)) return answer;
    final separator = answer.indexOf('\n\n');
    if (separator < 0) return answer;
    final unavailable = answer.substring(0, separator);
    final fallback = answer.substring(separator + 2);
    final localizedFallback = _answerInPreferredLanguage(
      userText,
      fallback,
      categoryId: categoryId,
      navigation: null,
    );
    return '$unavailable\n\n$localizedFallback';
  }

  Future<String?> _liveAccountAnswer(String text) async {
    final lower = text.toLowerCase();
    final session = ref.read(sessionProvider);
    final hindi = _prefersHindi(text);

    final bookingReference = RegExp(
      r'\bSHY-\d{4}-\d+\b',
      caseSensitive: false,
    ).firstMatch(text)?.group(0)?.toUpperCase();
    final cancelBookingRequested =
        lower.contains('cancel booking') ||
        lower.contains('cancel my booking') ||
        lower.contains('booking cancel') ||
        text.contains('बुकिंग रद्द') ||
        text.contains('बुकिंग कैंसिल');
    final rescheduleBookingRequested =
        lower.contains('reschedule booking') ||
        lower.contains('reschedule my booking') ||
        lower.contains('change my booking time') ||
        lower.contains('booking reschedule') ||
        text.contains('बुकिंग का समय बदल') ||
        text.contains('बुकिंग रीशेड्यूल');
    final bookAgainRequested =
        lower.contains('book again') ||
        lower.contains('rebook') ||
        lower.contains('book it again') ||
        lower.contains('dobara book') ||
        text.contains('फिर से बुक') ||
        text.contains('दोबारा बुक');
    final bookingQuestion =
        bookingReference != null ||
        cancelBookingRequested ||
        rescheduleBookingRequested ||
        bookAgainRequested ||
        lower.contains('my booking') ||
        lower.contains('my bookings') ||
        lower.contains('meri booking') ||
        lower.contains('mere booking') ||
        text.contains('मेरी बुकिंग') ||
        text.contains('मेरी booking') ||
        lower.contains('booking history') ||
        lower.contains('booking status') ||
        lower.contains('status of my booking') ||
        lower.contains('my latest booking') ||
        lower.contains('upcoming booking') ||
        lower.contains('cancelled booking') ||
        lower.contains('canceled booking') ||
        lower.contains('completed service') ||
        lower.contains('worker eta') ||
        lower.contains('booking eta') ||
        lower.contains('sahayak eta') ||
        lower.contains('sahayak location') ||
        lower.contains('worker location') ||
        lower.contains('live location') ||
        lower.contains('service address') ||
        lower.contains('booking address') ||
        lower.contains('track my') ||
        lower.contains('where is my sahayak') ||
        lower.contains('where is my service') ||
        text.contains('मेरी बुकिंग') ||
        text.contains('बुकिंग की स्थिति') ||
        text.contains('सहायक कहाँ है') ||
        text.contains('सेवा का पता');
    if (bookingQuestion) {
      if (session.isGuest) {
        return hindi
            ? 'Apni booking dekhne ke liye pehle sign in karein.'
            : 'Please sign in to view your booking information.';
      }
      final bookings = await _loadAccountBookings(session);
      if (bookings.isEmpty) {
        return hindi
            ? 'Aapke account mein koi booking record nahi mila.'
            : 'There are no bookings in your account.';
      }
      final requested = bookingReference == null
          ? null
          : _firstOrNull(
              bookings.where((b) => b.reference == bookingReference),
            );
      if (bookingReference != null && requested == null) {
        return hindi
            ? 'Mujhe is reference se koi booking nahi mili. Kripya reference check karke dobara bhejein.'
            : 'I could not find a booking with that reference. Please check it and try again.';
      }
      if (cancelBookingRequested || rescheduleBookingRequested) {
        final openBookings = bookings
            .where((booking) => !booking.status.isClosed)
            .toList();
        final target =
            requested ??
            (openBookings.length == 1 ? openBookings.single : null);
        if (target == null) {
          if (openBookings.length > 1) {
            final references = openBookings
                .take(5)
                .map((booking) => booking.reference)
                .join(', ');
            return hindi
                ? 'Aapki kai active bookings hain ($references). Sahi booking chunne ke liye uska reference bhejein.'
                : 'You have several active bookings ($references). Send the booking reference so I can open the right one.';
          }
          return hindi
              ? 'Aapke account mein badalne ke liye koi active booking nahi mili.'
              : 'I could not find an active booking to change.';
        }
        final canCancel =
            cancelBookingRequested &&
            session.role != UserRole.partner &&
            target.status.customerCanCancel;
        final canReschedule =
            rescheduleBookingRequested &&
            session.role != UserRole.partner &&
            target.status.canReschedule;
        if (!canCancel && !canReschedule) {
          return hindi
              ? 'Is booking ki current status mein yeh action available nahi hai.'
              : 'That action is not available for this booking in its current status.';
        }
        _setBookingAction(target, session);
        _accountActionLabel = canCancel
            ? 'Review cancellation'
            : 'Review reschedule';
        return canCancel
            ? (hindi
                  ? 'Maine booking kholne ka button diya hai. Cancel karne se pehle app mein details review karke confirm karein; maine abhi koi badlav nahi kiya.'
                  : 'I found the booking. Open it to review the cancellation in the app; the app will ask before submitting. I have not changed anything.')
            : (hindi
                  ? 'Maine booking kholne ka button diya hai. Naya samay chunne se pehle details review karein; maine abhi koi badlav nahi kiya.'
                  : 'I found the booking. Open it to review available times; the booking changes only after you choose a new slot. I have not changed anything.');
      }
      if (bookAgainRequested) {
        final completedBookings = bookings
            .where((booking) => booking.status == BookingStatus.completed)
            .toList();
        final target =
            requested ??
            (completedBookings.isEmpty ? null : completedBookings.first);
        if (target == null || target.status != BookingStatus.completed) {
          return hindi
              ? 'Mujhe dobara book karne ke liye koi completed booking nahi mili.'
              : 'I could not find a completed booking to book again.';
        }
        _setBookingAction(target, session);
        _accountActionLabel = hindi ? 'Booking kholen' : 'Open booking';
        return hindi
            ? 'Completed booking kholen, phir "Book Another Sahayak" chunein. Aap booking ko review karke app ke normal flow se aage badh sakte hain.'
            : 'Open the completed booking and choose "Book Another Sahayak" to continue through the usual booking flow.';
      }
      final liveLocationQuestion =
          lower.contains('where is my sahayak') ||
          lower.contains('sahayak location') ||
          lower.contains('worker location') ||
          lower.contains('live location') ||
          lower.contains('track my') ||
          text.contains('सहायक कहाँ है');
      final etaQuestion =
          lower.contains('eta') || lower.contains('arrival time');
      final serviceAddressQuestion =
          lower.contains('service address') ||
          lower.contains('booking address') ||
          lower.contains('where is my service') ||
          text.contains('सेवा का पता');
      final trackingQuestion = liveLocationQuestion || etaQuestion;
      Booking? selected;
      if (requested != null) {
        selected = requested;
      } else if (trackingQuestion) {
        selected =
            _firstOrNull(
              bookings.where((b) => b.status == BookingStatus.onTheWay),
            ) ??
            _firstOrNull(
              bookings.where((b) => b.status.isActive || b.status.isAccepted),
            );
      }
      if (trackingQuestion && selected == null) {
        return hindi
            ? 'Aapke paas abhi koi active booking nahi hai jiska live location ya ETA dikhaya ja sake.'
            : 'There is no active booking with a live location or ETA right now.';
      }
      selected ??= bookings.first;

      if (serviceAddressQuestion) {
        _setBookingAction(selected, session);
        return selected.address.trim().isEmpty
            ? (hindi
                  ? 'Is booking ke liye service address available nahi hai.'
                  : 'No service address is available for this booking.')
            : (hindi
                  ? 'Booking ${selected.reference} ka service address: ${selected.address}.'
                  : 'The service address for booking ${selected.reference} is ${selected.address}.');
      }

      if (trackingQuestion) {
        if (selected.status != BookingStatus.onTheWay &&
            !selected.status.isActive) {
          return hindi
              ? 'Booking ${selected.reference} abhi travel stage mein nahi hai, isliye live location available nahi hai.'
              : 'Booking ${selected.reference} is not in the travel stage, so live location is unavailable.';
        }
        try {
          final response = await ref
              .read(apiClientProvider)
              .get(ApiEndpoints.bookingLocation(selected.id));
          final data = response['data'] as Map<String, dynamic>;
          final lat = (data['lat'] as num?)?.toDouble();
          final lng = (data['lng'] as num?)?.toDouble();
          final eta = (data['etaMinutes'] as num?)?.toInt();
          final updated = DateTime.tryParse(
            data['updatedAt'] as String? ?? '',
          )?.toLocal();
          if (liveLocationQuestion && (lat == null || lng == null)) {
            return hindi
                ? 'Booking ${selected.reference} ke liye live location share nahi hui hai.'
                : 'No live location has been shared for booking ${selected.reference}.';
          }
          if (etaQuestion && eta == null && selected.etaMinutes == null) {
            return hindi
                ? 'Booking ${selected.reference} ke liye abhi ETA available nahi hai.'
                : 'No ETA is currently available for booking ${selected.reference}.';
          }
          _setBookingAction(selected, session);
          final reportedEta = eta ?? selected.etaMinutes;
          final etaText = !etaQuestion && !liveLocationQuestion
              ? ''
              : reportedEta == null
              ? ''
              : hindi
              ? ' Reported ETA lagbhag $reportedEta minute hai.'
              : ' Reported ETA: about $reportedEta minutes.';
          final updatedText = updated == null
              ? ''
              : ' Last update: ${_formatBookingDateTime(updated)}.';
          if (!liveLocationQuestion) {
            return hindi
                ? 'Booking ${selected.reference} ka status ${_statusInHindi(selected.status)} hai.$etaText'
                : 'Booking ${selected.reference} is ${selected.status.label.toLowerCase()}.$etaText';
          }
          return hindi
              ? 'Booking ${selected.reference} ki aakhri shared live location $lat, $lng hai.$etaText$updatedText'
              : 'The last shared live location for booking ${selected.reference} is $lat, $lng.$etaText$updatedText';
        } on NotFoundException {
          if (etaQuestion && selected.etaMinutes != null) {
            _setBookingAction(selected, session);
            return hindi
                ? 'Booking ${selected.reference} ka latest saved ETA lagbhag ${selected.etaMinutes} minute hai; live location available nahi hai.'
                : 'The latest saved ETA for booking ${selected.reference} is about ${selected.etaMinutes} minutes; live location is unavailable.';
          }
          return hindi
              ? 'Booking ${selected.reference} ke liye abhi live location ya ETA available nahi hai.'
              : 'No live location or ETA is currently available for booking ${selected.reference}.';
        }
      }

      final completedQuestion = lower.contains('completed');
      final cancelledQuestion =
          lower.contains('cancelled') || lower.contains('canceled');
      final historyQuestion =
          lower.contains('history') ||
          lower.contains('all my bookings') ||
          lower.contains('my bookings');
      final selectedBookings = completedQuestion
          ? bookings.where((b) => b.status == BookingStatus.completed).toList()
          : cancelledQuestion
          ? bookings.where((b) => b.status == BookingStatus.cancelled).toList()
          : historyQuestion || bookingReference != null
          ? requested == null
                ? bookings
                : [requested]
          : bookings
                .where(
                  (b) =>
                      !b.status.isClosed &&
                      b.scheduledAt.isAfter(DateTime.now()),
                )
                .toList();
      if (selectedBookings.isNotEmpty) {
        final latest = selectedBookings.first;
        _setBookingAction(latest, session);
        if (!historyQuestion && bookingReference != null) {
          return _bookingSummary(latest, hindi, includeAddress: false);
        }
      }
      if (hindi) {
        final label = completedQuestion
            ? 'completed bookings'
            : cancelledQuestion
            ? 'cancelled bookings'
            : historyQuestion
            ? 'bookings'
            : 'upcoming bookings';
        if (selectedBookings.isEmpty) return 'Aapki $label ki sankhya 0 hai.';
        final latest = selectedBookings.first;
        return 'Aapki $label ki sankhya ${selectedBookings.length} hai. Sabse recent: ${_bookingSummary(latest, true)}';
      }
      final label = completedQuestion
          ? 'completed bookings'
          : cancelledQuestion
          ? 'cancelled bookings'
          : historyQuestion
          ? 'bookings'
          : 'upcoming bookings';
      if (selectedBookings.isEmpty) return 'Your account has no $label.';
      final latest = selectedBookings.first;
      return 'Your account has ${selectedBookings.length} $label. The latest is ${_bookingSummary(latest, false)}';
    }

    final profileQuestion =
        lower.contains('my name') ||
        lower.contains('mera naam') ||
        lower.contains('meri profile') ||
        lower.contains('mere profile') ||
        lower.contains('my email') ||
        lower.contains('mera email') ||
        lower.contains('my phone') ||
        lower.contains('mera phone') ||
        lower.contains('my mobile') ||
        lower.contains('mera mobile') ||
        lower.contains('my saved address') ||
        lower.contains('mera address') ||
        lower.contains('meri address') ||
        text.contains('मेरा नाम') ||
        text.contains('मेरी प्रोफाइल') ||
        text.contains('मेरा ईमेल') ||
        text.contains('मेरा पता') ||
        lower.contains('my profile details') ||
        lower.contains('my email address') ||
        lower.contains('my contact details');
    if (profileQuestion) {
      if (session.isGuest) {
        return hindi
            ? 'Apni profile jankari dekhne ke liye pehle sign in karein.'
            : 'Please sign in to view your profile information.';
      }
      if (session.role == UserRole.partner) {
        ref.invalidate(sahayakProfileProvider);
        final profile = await ref.read(sahayakProfileProvider.future);
        return _profileAnswer(
          text,
          name: profile.fullName,
          email: profile.email,
          mobile: profile.mobile,
          address: profile.serviceAddress,
          hindi: hindi,
        );
      }
      ref.invalidate(userProfileProvider);
      final profile = await ref.read(userProfileProvider.future);
      return _profileAnswer(
        text,
        name: profile.fullName,
        email: profile.email,
        mobile: profile.mobile,
        address: profile.address,
        hindi: hindi,
      );
    }

    if (lower.contains('my notifications') ||
        lower.contains('meri notification') ||
        text.contains('मेरी नोटिफिकेशन') ||
        text.contains('मेरी सूचनाएँ') ||
        lower.contains('notification history') ||
        lower.contains('how many notifications')) {
      if (session.isGuest) {
        return hindi
            ? 'Apni notifications dekhne ke liye pehle sign in karein.'
            : 'Please sign in to view your notifications.';
      }
      ref.invalidate(notificationsProvider);
      final notifications = await ref.read(notificationsProvider.future);
      final unread = notifications.where((item) => item.unread).length;
      return hindi
          ? 'Aapke account mein ${notifications.length} notifications hain, jinmein $unread unread hain.'
          : 'Your account has ${notifications.length} notifications, including $unread unread.';
    }

    if (lower.contains('my subscription') ||
        lower.contains('free trial') ||
        lower.contains('trial remaining') ||
        lower.contains('current plan') ||
        lower.contains('expiry') ||
        lower.contains('expire') ||
        lower.contains('subscription expiry') ||
        lower.contains('subscription expires') ||
        lower.contains('my plan') ||
        lower.contains('meri subscription') ||
        lower.contains('mera plan') ||
        text.contains('सब्सक्रिप्शन') ||
        text.contains('मेरा प्लान')) {
      if (session.role != UserRole.partner) {
        return hindi
            ? 'Subscription access Sahayak accounts ke liye hai.'
            : 'Subscription access is available for Sahayak accounts.';
      }
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.partnerAccess);
      final items = response['data'] as List<dynamic>;
      final now = DateTime.now();
      final active =
          items
              .map((item) => item as Map<String, dynamic>)
              .where(
                (item) =>
                    item['revokedAt'] == null &&
                    DateTime.parse(item['expiresAt'] as String).isAfter(now),
              )
              .toList()
            ..sort(
              (a, b) => DateTime.parse(
                a['expiresAt'] as String,
              ).compareTo(DateTime.parse(b['expiresAt'] as String)),
            );
      if (active.isEmpty) {
        return hindi
            ? 'Backend mein aapke liye koi active complimentary access record nahi mila.'
            : 'The backend has no active complimentary access grant for your account.';
      }
      final limitedGrant = _firstOrNull(
        active.where((item) => item['usageLimit'] is num),
      );
      if (limitedGrant != null) {
        final limit = (limitedGrant['usageLimit'] as num).toInt();
        final used = (limitedGrant['usageCount'] as num? ?? 0).toInt();
        final remaining = math.max(0, limit - used);
        if (limitedGrant['reason'] == 'FREE_TRIAL' && remaining == 0) {
          return hindi
              ? 'Aapke 3 free booking acceptances istemal ho chuke hain. Aur bookings accept karne ke liye subscription chahiye.'
              : 'Your 3 free booking acceptances are used. You need a subscription to accept more bookings.';
        }
        return hindi
            ? 'Aapke paas $remaining free booking acceptances baaki hain.'
            : 'You have $remaining free booking acceptances remaining.';
      }
      final expiresAt = DateTime.parse(
        active.first['expiresAt'] as String,
      ).toLocal().toString().split(' ').first;
      return hindi
          ? 'Backend ke mutabik aapke paas ${active.length} active access grant hain. Sabse pehla $expiresAt ko expire hoga.'
          : 'The backend shows ${active.length} active access grants. The first expires on $expiresAt.';
    }

    if (lower.contains('my payment history') || lower.contains('my invoices')) {
      if (session.isGuest) {
        return hindi
            ? 'Apni payment jankari dekhne ke liye pehle sign in karein.'
            : 'Please sign in to view your payment information.';
      }
      if (lower.contains('my invoices')) {
        return hindi
            ? 'Invoice dekhne ke liye completed booking kholen aur Download invoice dabayein.'
            : 'Open a completed booking and choose Download invoice to view its invoice.';
      }
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.paymentHistory);
      final data = response['data'];
      final items = data is List
          ? data
          : data is Map<String, dynamic>
          ? data['items'] as List? ?? const []
          : const [];
      return hindi
          ? 'Backend par aapke payment history mein ${items.length} records hain.'
          : 'The backend returned ${items.length} payment-history records for your account.';
    }

    final supportTicketQuestion =
        lower.contains('support ticket') ||
        lower.contains('support request') ||
        lower.contains('my tickets') ||
        lower.contains('ticket status') ||
        text.contains('मेरी सहायता') ||
        text.contains('सपोर्ट टिकट');
    if (supportTicketQuestion) {
      if (session.isGuest) {
        return hindi
            ? 'Apne support requests dekhne ke liye pehle sign in karein.'
            : 'Please sign in to view your support requests.';
      }
      final tickets = await ref
          .read(supportTicketsProvider.notifier)
          .loadFromBackend();
      _accountActionRoute = '/support';
      _accountActionLabel = hindi ? 'Support kholen' : 'Open Support';
      if (tickets.isEmpty) {
        return hindi
            ? 'Backend par aapke account ke liye koi support request nahi mili.'
            : 'The backend has no support requests for your account.';
      }
      final reference = RegExp(
        r'\bSUP-\d{4}-\d+\b',
        caseSensitive: false,
      ).firstMatch(text)?.group(0)?.toUpperCase();
      final ticket = reference == null
          ? tickets.first
          : _firstOrNull(tickets.where((item) => item.reference == reference));
      if (ticket == null) {
        return hindi
            ? 'Is reference ka support request aapke account mein nahi mila.'
            : 'I could not find that support reference in your account.';
      }
      final status = switch (ticket.status) {
        SupportTicketStatus.open => hindi ? 'open hai' : 'is open',
        SupportTicketStatus.inProgress =>
          hindi ? 'par kaam chal raha hai' : 'is in progress',
        SupportTicketStatus.resolved =>
          hindi ? 'resolve ho chuka hai' : 'is resolved',
        SupportTicketStatus.closed => hindi ? 'band ho chuka hai' : 'is closed',
      };
      return hindi
          ? 'Aapka support request ${ticket.reference} $status.'
          : 'Your support request ${ticket.reference} $status.';
    }

    final unavailableAccountDataQuestion =
        (lower.contains('wallet') &&
            (lower.contains('my ') || lower.contains('balance'))) ||
        lower.contains('my coupon') ||
        lower.contains('my offer') ||
        lower.contains('offers for me') ||
        lower.contains('referral bonus') ||
        lower.contains('my referral') ||
        lower.contains('my referral code');
    if (unavailableAccountDataQuestion) {
      if (session.isGuest) {
        return hindi
            ? 'Apni account jankari ke liye pehle sign in karein.'
            : 'Please sign in to ask about your account information.';
      }
      _accountActionRoute = '/support';
      _accountActionLabel = hindi ? 'Support kholen' : 'Open Support';
      return hindi
          ? 'Main wallet, coupon ya referral data ko abhi backend se verify nahi kar sakta, isliye guess nahi karunga. Madad ke liye Support kholen.'
          : 'I cannot verify wallet, coupon, or referral data from your account yet, so I will not guess. Open Support for help.';
    }

    return null;
  }

  Future<List<Booking>> _loadAccountBookings(Session session) async {
    final bookings = <Booking>[];
    var page = 1;
    while (true) {
      final response = await ref
          .read(apiClientProvider)
          .get(
            ApiEndpoints.bookings,
            queryParams: {'page': '$page', 'limit': '50'},
          );
      final data = response['data'] as Map<String, dynamic>;
      for (final item in data['items'] as List) {
        bookings.add(Booking.fromJson(item as Map<String, dynamic>));
      }
      if (data['hasMore'] != true) break;
      page++;
    }

    return bookings
        .where(
          (booking) => session.role == UserRole.partner
              ? booking.sahayakId == session.id
              : booking.customerId == session.id,
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  void _setBookingAction(Booking booking, Session session) {
    _accountActionRoute = session.role == UserRole.partner
        ? '/p/booking/${Uri.encodeComponent(booking.id)}'
        : '/booking/${Uri.encodeComponent(booking.id)}';
    _accountActionLabel = 'Open Booking';
  }

  String _bookingSummary(
    Booking booking,
    bool hindi, {
    bool includeAddress = false,
  }) {
    final schedule = _formatBookingDateTime(booking.scheduledAt);
    final address = includeAddress && booking.address.trim().isNotEmpty
        ? (hindi
              ? ', address ${booking.address}'
              : ', address ${booking.address}')
        : '';
    return hindi
        ? '${booking.reference}, ${booking.service}, ${_statusInHindi(booking.status)}, scheduled $schedule$address.'
        : '${booking.reference}, ${booking.service}, ${booking.status.label.toLowerCase()}, scheduled $schedule$address.';
  }

  String _formatBookingDateTime(DateTime value) {
    final local = value.toLocal();
    final date =
        '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    return '$date $time';
  }

  T? _firstOrNull<T>(Iterable<T> values) {
    final iterator = values.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }

  String _profileAnswer(
    String question, {
    required String name,
    required String email,
    required String mobile,
    required String address,
    required bool hindi,
  }) {
    final lower = question.toLowerCase();
    final devanagari = _usesDevanagari(question);
    final wantsEmail = lower.contains('email') || question.contains('ईमेल');
    final wantsMobile =
        lower.contains('phone') ||
        lower.contains('mobile') ||
        question.contains('फोन') ||
        question.contains('मोबाइल');
    final wantsAddress =
        lower.contains('address') ||
        lower.contains('pata') ||
        question.contains('पता');
    final wantsName =
        lower.contains('name') ||
        lower.contains('naam') ||
        question.contains('नाम');

    if (wantsEmail) {
      if (email.isEmpty) {
        return hindi
            ? devanagari
                  ? 'आपकी प्रोफ़ाइल में ईमेल पता सेव नहीं है।'
                  : 'Aapke profile mein email address save nahi hai.'
            : 'There is no email address saved in your profile.';
      }
      return hindi
          ? devanagari
                ? 'आपकी प्रोफ़ाइल का ईमेल पता $email है।'
                : 'Aapke profile ka email address $email hai.'
          : 'Your profile email address is $email.';
    }
    if (wantsMobile) {
      if (mobile.isEmpty) {
        return hindi
            ? devanagari
                  ? 'आपकी प्रोफ़ाइल में फ़ोन नंबर सेव नहीं है।'
                  : 'Aapke profile mein phone number save nahi hai.'
            : 'There is no phone number saved in your profile.';
      }
      return hindi
          ? devanagari
                ? 'आपकी प्रोफ़ाइल का फ़ोन नंबर $mobile है।'
                : 'Aapke profile ka phone number $mobile hai.'
          : 'Your profile phone number is $mobile.';
    }
    if (wantsAddress) {
      if (address.isEmpty) {
        return hindi
            ? devanagari
                  ? 'आपकी प्रोफ़ाइल में पता सेव नहीं है।'
                  : 'Aapke profile mein address save nahi hai.'
            : 'There is no address saved in your profile.';
      }
      return hindi
          ? devanagari
                ? 'आपकी प्रोफ़ाइल का पता $address है।'
                : 'Aapke profile ka address $address hai.'
          : 'Your profile address is $address.';
    }
    if (wantsName) {
      return hindi
          ? devanagari
                ? 'आपकी प्रोफ़ाइल पर नाम $name है।'
                : 'Aapke profile par naam $name hai.'
          : 'Your profile name is $name.';
    }
    final fields = <String>[
      if (name.isNotEmpty) hindi ? 'naam $name' : 'name $name',
      if (email.isNotEmpty) hindi ? 'email $email' : 'email $email',
      if (mobile.isNotEmpty) hindi ? 'phone $mobile' : 'phone $mobile',
      if (address.isNotEmpty) hindi ? 'address $address' : 'address $address',
    ];
    if (fields.isEmpty) {
      return hindi
          ? 'Aapke profile mein abhi koi details save nahi hain.'
          : 'There are no profile details saved on your account yet.';
    }
    if (!hindi) return 'Your saved profile details are: ${fields.join(', ')}.';
    if (devanagari) {
      final hindiFields = <String>[
        if (name.isNotEmpty) 'नाम $name',
        if (email.isNotEmpty) 'ईमेल $email',
        if (mobile.isNotEmpty) 'फ़ोन $mobile',
        if (address.isNotEmpty) 'पता $address',
      ];
      return 'आपकी सेव की गई प्रोफ़ाइल जानकारी: ${hindiFields.join(', ')}.';
    }
    return 'Aapke profile ki saved details: ${fields.join(', ')}.';
  }

  ({String route, String label})? _navigationIntent(String text) {
    final lower = text.toLowerCase();
    final session = ref.read(sessionProvider);
    final navigationRequested =
        RegExp(
          r'\b(open|take me|navigate|where is|where are|where can i|go to|show me|view my)\b',
        ).hasMatch(lower) ||
        RegExp(r'\b(kholo|kholiye|dikhao|jao|le chalo)\b').hasMatch(lower) ||
        text.contains('खोल') ||
        text.contains('दिखा') ||
        text.contains('ले चल') ||
        text.contains('कहाँ है');
    if (!navigationRequested) return null;
    if (lower.contains('logout') ||
        lower.contains('log out') ||
        lower.contains('sign out') ||
        lower.contains('security') ||
        text.contains('सुरक्षा')) {
      return (route: '/security', label: 'Open Security & Privacy');
    }
    if (lower.contains('privacy') ||
        lower.contains('terms') ||
        lower.contains('policy')) {
      return (route: '/legal', label: 'Open Privacy & Terms');
    }
    if (lower.contains('profile') || text.contains('प्रोफ़ाइल')) {
      return (
        route: session.isGuest
            ? '/g/profile'
            : session.role == UserRole.partner
            ? '/p/profile'
            : '/profile',
        label: 'Open Profile',
      );
    }
    if (lower.contains('address') ||
        lower.contains('document') ||
        text.contains('पता') ||
        text.contains('दस्तावेज़')) {
      return (
        route: session.role == UserRole.partner ? '/p/profile' : '/profile',
        label: 'Open Profile',
      );
    }
    if (lower.contains('booking') ||
        lower.contains('bookings') ||
        text.contains('बुकिंग')) {
      return (
        route: session.role == UserRole.partner ? '/p/jobs' : '/bookings',
        label: 'Open Bookings',
      );
    }
    if (lower.contains('favourite') || lower.contains('favorite')) {
      return session.role == UserRole.partner
          ? (route: '/p/profile', label: 'Open Profile')
          : (route: '/favourites', label: 'Open Favourites');
    }
    if (lower.contains('earning') && session.role == UserRole.partner) {
      return (route: '/p/earnings', label: 'Open Earnings');
    }
    if (lower.contains('notification') || text.contains('सूचना')) {
      return (
        route: session.role == UserRole.partner
            ? '/partner/notifications'
            : '/notifications',
        label: 'Open Notifications',
      );
    }
    if (lower.contains('support') ||
        lower.contains('help') ||
        text.contains('मदद')) {
      return (route: '/support', label: 'Open Support');
    }
    if (lower.contains('payment')) {
      return (route: '/payments', label: 'Open Payments');
    }
    if ((lower.contains('subscription') || text.contains('सब्सक्रिप्शन')) &&
        session.role == UserRole.partner) {
      return (route: '/subscriptions', label: 'Open Subscription');
    }
    if (lower.contains('live job') ||
        lower.contains('live-job') ||
        text.contains('लाइव जॉब')) {
      return (route: '/live-jobs', label: 'Open Live Work');
    }
    if (lower.contains('home') || text.contains('होम')) {
      return (
        route: session.role == UserRole.partner
            ? '/p/home'
            : session.isGuest
            ? '/g/home'
            : '/home',
        label: 'Go to Home',
      );
    }
    if (lower.contains('categor') ||
        lower.contains('search') ||
        text.contains('सेवा') ||
        text.contains('खोज')) {
      return (
        route: session.isGuest
            ? '/g/search'
            : session.role == UserRole.partner
            ? '/p/profile'
            : '/search',
        label: session.role == UserRole.partner
            ? 'Open Profile'
            : 'Browse Categories',
      );
    }
    if (lower.contains('setting')) {
      return (
        route: session.isGuest
            ? '/g/profile'
            : session.role == UserRole.partner
            ? '/p/profile'
            : '/profile',
        label: 'Open Profile Settings',
      );
    }
    return null;
  }

  String _navigationAnswer(({String route, String label}) navigation) =>
      'I can take you there. Tap "${navigation.label}" below when you are ready.';

  String _serviceName(String categoryId) => switch (categoryId) {
    'plumber' => 'plumbing service',
    'electrician' => 'electrical service',
    'ac-repair' => 'AC repair service',
    'cleaner' => 'cleaning service',
    'painter' => 'painting service',
    'carpenter' => 'carpentry service',
    _ => 'service',
  };

  String _navigationActionLabel(
    String text,
    ({String route, String label}) navigation,
  ) {
    if (!_prefersHindi(text)) return navigation.label;
    if (_usesDevanagari(text)) {
      return switch (navigation.route) {
        '/security' => 'सुरक्षा और गोपनीयता खोलें',
        '/profile' || '/p/profile' || '/g/profile' => 'प्रोफ़ाइल खोलें',
        '/bookings' => 'बुकिंग खोलें',
        '/p/jobs' => 'जॉब खोलें',
        '/notifications' || '/partner/notifications' => 'सूचनाएँ खोलें',
        '/support' => 'सहायता खोलें',
        '/favourites' => 'पसंदीदा देखें',
        '/p/earnings' => 'कमाई देखें',
        _ => navigation.label,
      };
    }
    return switch (navigation.route) {
      '/security' => 'Suraksha aur Privacy kholen',
      '/profile' || '/p/profile' || '/g/profile' => 'Profile kholen',
      '/bookings' => 'Bookings kholen',
      '/p/jobs' => 'Bookings kholen',
      '/notifications' || '/partner/notifications' => 'Notifications kholen',
      '/support' => 'Support kholen',
      '/payments' => 'Payments kholen',
      '/favourites' => 'Favourites dekhein',
      '/p/earnings' => 'Earnings dekhein',
      '/subscriptions' => 'Subscription kholen',
      '/live-jobs' => 'Live Work kholen',
      '/search' || '/g/search' => 'Services dekhein',
      _ => navigation.label,
    };
  }

  String? _categoryBrowseRoute(String categoryId) {
    final session = ref.read(sessionProvider);
    if (session.role == UserRole.partner) return null;
    final prefix = session.isGuest
        ? '/g/search/category/'
        : '/search/category/';
    return '$prefix${Uri.encodeComponent(categoryId)}';
  }

  String _localizedBrowseLabel(String text) =>
      _prefersHindi(text) ? 'Paas ke Sahayak dekhein' : 'See nearby Sahayaks';

  bool _prefersHindi(String text) {
    if (_usesDevanagari(text)) return true;
    final lower = text.toLowerCase();
    return RegExp(
      r'\b(namaste|namaskar|kaise|kahan|kahaan|mera|meri|mere|mujhe|aap|aapka|hai|hain|hoon|hu|kya|kyun|chahiye|batao|dikhao|karu|karo|karein|ab|aur|shukriya|dhanyavaad|pata|naam)\b',
    ).hasMatch(lower);
  }

  bool _usesDevanagari(String text) =>
      text.runes.any((rune) => rune >= 0x0900 && rune <= 0x097F);

  bool _isContextualFollowUp(String text) {
    final lower = text.toLowerCase();
    return RegExp(
          r'\b(what now|what next|what should i do|what do i do|is it safe|can i do it|next step|aur kya|ab kya|ab kya karu|ab kya karoon|kya karna chahiye)\b',
        ).hasMatch(lower) ||
        text.contains('अब क्या') ||
        text.contains('क्या करूँ') ||
        text.contains('क्या करना चाहिए');
  }

  String? _householdTopicFor(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('gas') ||
        text.contains('गैस') ||
        lower.contains('cylinder')) {
      return 'gas';
    }
    if (lower.contains('electric shock') ||
        lower.contains('someone got shocked') ||
        text.contains('करंट लगा') ||
        text.contains('बिजली का झटका')) {
      return 'electric-shock';
    }
    if (lower.contains('washing machine') ||
        lower.contains('refrigerator') ||
        lower.contains('fridge') ||
        lower.contains('microwave') ||
        lower.contains('water purifier') ||
        lower.contains('geyser') ||
        lower.contains('appliance')) {
      return 'appliances';
    }
    if (lower.contains('tap') ||
        lower.contains('pipe') ||
        lower.contains('water') ||
        lower.contains('plumb') ||
        lower.contains('drain') ||
        lower.contains('leak') ||
        text.contains('नल') ||
        text.contains('पानी') ||
        text.contains('लीक')) {
      return 'plumber';
    }
    if (lower.contains('babysit') ||
        lower.contains('baby sitter') ||
        lower.contains('child care') ||
        lower.contains('newborn care')) {
      return 'babysitter';
    }
    if (lower.contains('garden') ||
        lower.contains('gardener') ||
        lower.contains('lawn') ||
        lower.contains('plant disease')) {
      return 'gardener';
    }
    if (lower.contains('mechanic') ||
        lower.contains('car won') ||
        lower.contains('vehicle') ||
        lower.contains('flat tyre') ||
        lower.contains('flat tire') ||
        lower.contains('puncture') ||
        lower.contains('brake problem')) {
      return 'mechanic';
    }
    if (lower.contains('pest') ||
        lower.contains('cockroach') ||
        lower.contains('termite') ||
        lower.contains('bed bug') ||
        lower.contains('rodent')) {
      return 'pest-control';
    }
    if (lower.contains('security guard') ||
        lower.contains('night guard') ||
        lower.contains('event security')) {
      return 'security';
    }
    if (lower.contains('tailor') ||
        lower.contains('stitching') ||
        lower.contains('alteration') ||
        lower.contains('clothes repair')) {
      return 'tailor';
    }
    if (lower.contains('tutor') ||
        lower.contains('teacher') ||
        lower.contains('tuition') ||
        lower.contains('homework')) {
      return 'tutor';
    }
    if (lower.contains('driver') ||
        lower.contains('driving') ||
        lower.contains('airport pickup') ||
        lower.contains('outstation trip')) {
      return 'driver';
    }
    if (lower.contains('fan') ||
        lower.contains('wire') ||
        lower.contains('switch') ||
        lower.contains('electric') ||
        lower.contains('power') ||
        text.contains('बिजली') ||
        text.contains('तार') ||
        text.contains('पंखा')) {
      return 'electrician';
    }
    if (lower.contains('ac') ||
        lower.contains('cool') ||
        lower.contains('cooling') ||
        text.contains('एसी') ||
        text.contains('ठंडा')) {
      return 'ac-repair';
    }
    if (lower.contains('clean') ||
        lower.contains('room') ||
        lower.contains('wash') ||
        text.contains('सफाई')) {
      return 'cleaner';
    }
    if (lower.contains('paint') ||
        lower.contains('wall') ||
        text.contains('दीवार')) {
      return 'painter';
    }
    if (lower.contains('door') ||
        lower.contains('wood') ||
        lower.contains('furniture') ||
        text.contains('दरवाज़ा') ||
        text.contains('फर्नीचर')) {
      return 'carpenter';
    }
    return null;
  }

  String _promptForHouseholdTopic(String topic) => switch (topic) {
    'gas' => 'gas leak',
    'electric-shock' => 'electric shock',
    'plumber' => 'tap is leaking',
    'electrician' => 'wire is damaged',
    'ac-repair' => 'ac is not cooling',
    'appliances' => 'washing machine is not working',
    'babysitter' => 'I need childcare help',
    'driver' => 'I need a driver for a trip',
    'gardener' => 'I need help with garden maintenance',
    'mechanic' => 'my vehicle has a problem',
    'pest-control' => 'I have a pest problem',
    'security' => 'I need security help',
    'tailor' => 'I need clothing alterations',
    'tutor' => 'I need a tutor',
    'cleaner' => 'cleaning',
    'painter' => 'paint wall',
    'carpenter' => 'door is stuck',
    _ => topic,
  };

  String _statusInHindi(BookingStatus status) => switch (status) {
    BookingStatus.pending => 'pending',
    BookingStatus.accepted => 'accepted',
    BookingStatus.onTheWay => 'raaste mein',
    BookingStatus.arrived => 'pahunch gaye hain',
    BookingStatus.startOtpVerified ||
    BookingStatus.inProgress => 'kaam chal raha hai',
    BookingStatus.completionSubmitted => 'completion ka intezaar hai',
    BookingStatus.completionOtpVerified => 'kaam poora ho raha hai',
    BookingStatus.completed => 'poori ho gayi',
    BookingStatus.declined => 'declined',
    BookingStatus.cancelled => 'cancelled',
  };

  String _answerInPreferredLanguage(
    String userText,
    String answer, {
    required String? categoryId,
    required ({String route, String label})? navigation,
  }) {
    if (!_prefersHindi(userText)) return answer;
    final devanagari = _usesDevanagari(userText);
    if (navigation != null) {
      return devanagari
          ? 'मैं आपको वहाँ ले जा सकता हूँ। तैयार हों तो नीचे दिया बटन दबाएँ।'
          : 'Main aapko wahan le ja sakta hoon. Taiyaar hon to neeche diya button dabayein.';
    }
    final lower = userText.toLowerCase();
    final topic = _householdTopicFor(userText) ?? _lastHouseholdTopic;
    if (topic == 'gas') {
      return devanagari
          ? 'तुरंत उस जगह से बाहर निकलें। आग न जलाएँ और बिजली के स्विच न चलाएँ। सुरक्षित जगह से आपातकालीन सेवा या गैस प्रदाता को संपर्क करें। खतरा टलने के बाद ही सेवा बुक करें।'
          : 'Turant jagah se bahar niklein. Aag na jalayein aur electrical switches na chalayein. Safe jagah se emergency service ya gas provider ko contact karein. Khatra talne ke baad hi service book karein.';
    }
    if (topic == 'electric-shock') {
      return devanagari
          ? 'बिजली चालू हो सकती है तो व्यक्ति या उपकरण को न छुएँ। सुरक्षित हो तभी ब्रेकर से बिजली बंद करें और आपातकालीन सेवा बुलाएँ। खुद मरम्मत न करें।'
          : 'Power on ho sakti hai to vyakti ya equipment ko na chhuyein. Safe ho tabhi breaker se power band karein aur emergency service bulayein. Khud repair na karein.';
    }
    if (lower.contains('thank') ||
        lower.contains('thanks') ||
        lower.contains('shukriya') ||
        userText.contains('धन्यवाद')) {
      return devanagari
          ? 'आपका स्वागत है! मदद करके खुशी हुई।'
          : 'Aapka swagat hai! Madad karke khushi hui.';
    }
    if (lower.contains('bye') ||
        lower.contains('goodbye') ||
        lower.contains('alvida')) {
      return devanagari
          ? 'अलविदा! अपना ख्याल रखें। ज़रूरत हो तो मैं यहीं हूँ।'
          : 'Alvida! Apna khayal rakhein. Zaroorat ho to main yahin hoon.';
    }
    if (categoryId == 'plumber') {
      return devanagari
          ? 'पहले पास का पानी का वाल्व बंद करें और रिसाव के नीचे बाल्टी रखें। टूटी फिटिंग को ज़ोर से न कसें। प्लंबर से जाँच करवाएँ।'
          : 'Pehle paas ka paani ka valve band karein aur leak ke neeche balti rakhein. Tooti fitting ko zor se na kasen. Plumber se jaanch karvayein.';
    }
    if (categoryId == 'electrician') {
      return devanagari
          ? 'तार या उपकरण छूने से पहले, सुरक्षित हो तो मेन बिजली बंद करें। खराब हिस्से खुद न खोलें; इलेक्ट्रीशियन से जाँच करवाएँ।'
          : 'Wire ya appliance chhoone se pehle, safe ho to main power band karein. Damaged parts khud na kholen; electrician se jaanch karvayein.';
    }
    if (categoryId == 'ac-repair') {
      return devanagari
          ? 'पहले बिजली की सप्लाई और दिखने वाला फ़िल्टर जाँचें। बिजली अलग किए बिना AC के अंदर के हिस्से न खोलें; तकनीशियन से जाँच करवाएँ।'
          : 'Pehle power supply aur visible filter check karein. Power isolate kiye bina AC ke andar ke parts na kholen; technician se jaanch karvayein.';
    }
    if (categoryId == 'cleaner') {
      return devanagari
          ? 'कमरे में हवा आने-जाने दें और सफ़ाई के रसायनों को आपस में न मिलाएँ। गहरी सफ़ाई के लिए क्लीनर से मदद लें।'
          : 'Kamre mein hawa aane dein aur cleaning chemicals ko aapas mein na milayein. Deep cleaning ke liye cleaner se madad lein.';
    }
    if (categoryId == 'painter') {
      return devanagari
          ? 'नमी या फफूँद वाली दीवार पर तब तक पेंट न करें जब तक नमी का कारण ठीक न हो। दीवार सूखने के बाद पेंटर से काम करवाएँ।'
          : 'Nami ya mold wali deewar par tab tak paint na karein jab tak nami ka kaaran theek na ho. Deewar sookhne ke baad painter se kaam karvayein.';
    }
    if (categoryId == 'carpenter') {
      return devanagari
          ? 'फँसे हुए दरवाज़े को ज़ोर से न खींचें और भारी फ़र्नीचर अकेले न हटाएँ। बढ़ई से कुंडी, कब्ज़े या लकड़ी की जाँच करवाएँ।'
          : 'Atke darwaze ko zor se na kheenchein aur bhaari furniture akele na hatayein. Carpenter se latch, hinge ya lakdi ki jaanch karvayein.';
    }
    if (categoryId == 'driver') {
      return devanagari
          ? 'कृपया यात्रा का समय और पिकअप क्षेत्र बताएँ। मैं उपलब्ध सेवा विकल्प दिखा सकता हूँ।'
          : 'Kripya trip ka time aur pickup area batayein. Main available service options dikha sakta hoon.';
    }
    if (categoryId == 'tutor') {
      return devanagari
          ? 'कृपया विषय और विद्यार्थी की उम्र बताएँ। मैं उपयुक्त ट्यूटर खोजने में मदद कर सकता हूँ।'
          : 'Kripya subject aur student ki age batayein. Main suitable tutor dhoondhne mein madad kar sakta hoon.';
    }
    if (categoryId == 'appliances') {
      return devanagari
          ? 'सुरक्षित हो तो उपकरण बंद करके प्लग निकालें। धुआँ, जलने की गंध, चिंगारी या करंट हो तो दूर रहें और सुरक्षित हो तभी ब्रेकर से बिजली बंद करें। उपकरण न खोलें; Sahayak Appliances सेवा देखें।'
          : 'Safe ho to appliance band karke plug nikaalein. Smoke, burning smell, sparks ya shock ho to door rahein aur safe ho tabhi breaker se power band karein. Appliance na kholen; Sahayak Appliances service dekhein.';
    }
    if (categoryId == 'babysitter') {
      return devanagari
          ? 'कृपया बच्चे की उम्र, देखभाल के घंटे और क्षेत्र बताएँ। मैं Sahayak babysitting सेवा खोजने में मदद कर सकता हूँ।'
          : 'Kripya bachche ki age, care ke hours aur area batayein. Main Sahayak babysitting service dhoondhne mein madad kar sakta hoon.';
    }
    if (categoryId == 'gardener') {
      return devanagari
          ? 'बिजली वाले बागवानी उपकरण और रसायनों से बच्चों व पालतू जानवरों को दूर रखें। बताइए आपको लॉन, पौधों या trimming में क्या मदद चाहिए।'
          : 'Powered garden tools aur chemicals se bachchon aur pets ko door rakhein. Batayein aapko lawn, plants ya trimming mein kya madad chahiye.';
    }
    if (categoryId == 'mechanic') {
      return devanagari
          ? 'अगर वाहन सड़क पर है, तो ट्रैफ़िक से दूर सुरक्षित जगह जाएँ और संभव हो तो hazard lights चालू करें। ट्रैफ़िक के बीच मरम्मत न करें; Sahayak Mechanic देखें।'
          : 'Agar vehicle road par hai, traffic se door safe jagah par jaayein aur ho sake to hazard lights on karein. Traffic mein repair na karein; Sahayak Mechanic dekhein.';
    }
    if (categoryId == 'pest-control') {
      return devanagari
          ? 'बच्चों और पालतू जानवरों को प्रभावित जगह से दूर रखें। रसायन न मिलाएँ और लेबल के निर्देशों के बिना उनका उपयोग न करें; Sahayak Pest Control सेवा देखें।'
          : 'Bachchon aur pets ko affected jagah se door rakhein. Chemicals na milayein aur label ke bina use na karein; Sahayak Pest Control service dekhein.';
    }
    if (categoryId == 'security') {
      return devanagari
          ? 'कृपया क्षेत्र, तारीख़ें और आवश्यक समय बताएँ। मैं Sahayak Security सेवाएँ खोजने में मदद कर सकता हूँ।'
          : 'Kripya area, dates aur required hours batayein. Main Sahayak Security services dhoondhne mein madad kar sakta hoon.';
    }
    if (categoryId == 'tailor') {
      return devanagari
          ? 'कृपया बताएँ किस कपड़े की सिलाई या alteration चाहिए। मैं Sahayak Tailor खोजने में मदद कर सकता हूँ।'
          : 'Kripya batayein kis kapde ki stitching ya alteration chahiye. Main Sahayak Tailor dhoondhne mein madad kar sakta hoon.';
    }
    if (lower.contains('beauty') ||
        lower.contains('salon') ||
        lower.contains('makeup')) {
      return devanagari
          ? 'उपलब्ध सेवाएँ देखने के लिए Browse Categories खोलें। ऐप कैटलॉग में Beauty सेवा की पुष्टि नहीं है, इसलिए मैं कोई अप्रमाणित listing नहीं दिखाऊँगा।'
          : 'Available services ke liye Browse Categories kholen. App catalogue mein Beauty service confirm nahi hai, isliye main unverified listing nahi dikhaunga.';
    }
    if (answer.startsWith('Please describe which part is affected')) {
      return devanagari
          ? 'कृपया बताएँ कि कौन-सा हिस्सा प्रभावित है और क्या बदला। मैं सुरक्षित अगला कदम और सही सेवा सुझा सकता हूँ।'
          : 'Kripya batayein kaunsa hissa prabhavit hai aur kya badla. Main safe agla kadam aur sahi service suggest kar sakta hoon.';
    }
    if (answer.startsWith('I cannot inspect the attachment')) {
      return devanagari
          ? 'मैं इस चैट में फ़ोटो या वीडियो देख नहीं सकता। कृपया लक्षण बताएँ; खराब बिजली, गैस या भारी उपकरण न चलाएँ।'
          : 'Main is chat mein photo ya video dekh nahi sakta. Kripya symptoms batayein; damaged electrical, gas ya heavy equipment na chalayein.';
    }
    if (RegExp(r'\b(hi|hello|namaste|namaskar)\b').hasMatch(lower)) {
      return devanagari
          ? 'नमस्ते! मैं राजू हूँ। आज मैं आपकी कैसे मदद कर सकता हूँ?'
          : 'Namaste! Main Raju hoon. Aaj main aapki kaise madad kar sakta hoon?';
    }
    if (lower.contains('kaise ho') || lower.contains('how are you')) {
      return devanagari
          ? 'मैं ठीक हूँ, धन्यवाद! आपको किस चीज़ में मदद चाहिए?'
          : 'Main badhiya hoon, dhanyavaad! Aapko kis cheez mein madad chahiye?';
    }
    if (answer.startsWith('To book a Sahayak:')) {
      return devanagari
          ? 'बुक करने के लिए Search में सेवा चुनें, Sahayak की प्रोफ़ाइल और कीमत देखें, फिर पता और समय चुनकर विवरण की पुष्टि करें। अपनी बुकिंग में स्थिति देख सकते हैं।'
          : 'Booking ke liye Search mein service chunein, Sahayak ki profile aur rate dekhein, phir address aur time select karke details confirm karein. Booking mein status dekh sakte hain.';
    }
    return answer;
  }

  Future<void> _scrollToLatest() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (!_scrollController.hasClients) return;
    await _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  ({String answer, String? categoryId}) _analyse(String text) {
    final lower = text.toLowerCase().trim().replaceAll(RegExp(r'[!.?,]+$'), '');
    if (lower == 'hi' ||
        lower == 'hello' ||
        lower == 'hey' ||
        lower == 'namaste' ||
        lower == 'namaskar' ||
        lower == 'good morning' ||
        lower == 'good afternoon' ||
        lower == 'good evening' ||
        lower == 'good night' ||
        text.contains('नमस्ते') ||
        text.contains('नमस्कार')) {
      final greeting = switch (lower) {
        'good morning' => 'Good morning! How can I help you today?',
        'good afternoon' => 'Good afternoon! How can I help you today?',
        'good evening' => 'Good evening! How can I help you today?',
        'good night' => 'Good night! Take care and rest well.',
        _ =>
          lower == 'namaste' || lower == 'namaskar'
              ? 'Namaste! Main Raju hoon. Aaj main aapki kaise madad kar sakta hoon?'
              : text.contains('नमस्कार')
              ? 'नमस्कार! मैं राजू हूँ। आज मैं आपकी कैसे मदद कर सकता हूँ?'
              : text.contains('नमस्ते')
              ? 'नमस्ते! मैं राजू हूँ। आज मैं आपकी कैसे मदद कर सकता हूँ?'
              : 'Hi! I am Raju. How can I help you today?',
      };
      return (answer: greeting, categoryId: null);
    }
    if (lower.contains('how are you') ||
        lower.contains('kaise ho') ||
        text.contains('कैसे हो') ||
        text.contains('कैसी हो')) {
      return (
        answer: text.contains('हो')
            ? 'मैं ठीक हूँ, धन्यवाद! आपको किस चीज़ में मदद चाहिए?'
            : 'I am doing well, thank you! How can I help you?',
        categoryId: null,
      );
    }
    if (lower.contains('thank') ||
        lower.contains('thanks') ||
        lower.contains('shukriya') ||
        text.contains('धन्यवाद')) {
      return (answer: 'You are welcome! I am happy to help.', categoryId: null);
    }
    if (lower == 'bye' ||
        lower.contains('goodbye') ||
        lower.contains('see you') ||
        lower.contains('take care') ||
        text.contains('अलविदा')) {
      return (
        answer: 'Goodbye! Take care, and I will be here if you need help.',
        categoryId: null,
      );
    }
    if (lower.contains('who are you') ||
        lower.contains('what can you do') ||
        lower.contains('tell me about yourself') ||
        lower.contains('nice to meet you')) {
      return (
        answer:
            'I am Raju, your Sahayak assistant. I can explain app features, help you find the right service, share safe first steps, and guide you to your bookings and account screens.',
        categoryId: null,
      );
    }
    if (_categoryId != null &&
        (lower.contains('book') ||
            lower.contains('tomorrow') ||
            lower.contains('morning') ||
            lower.contains('evening'))) {
      return (
        answer:
            'I understand you want to book a ${_serviceName(_categoryId!)}. Choose a nearby Sahayak below, then review the time and booking details before confirming.',
        categoryId: _categoryId,
      );
    }
    if (lower.contains('free trial') ||
        lower.contains('subscription') ||
        lower.contains('current plan') ||
        lower.contains('plan end') ||
        lower.contains('subscription end') ||
        lower.contains('expiry') ||
        lower.contains('expire')) {
      final session = ref.read(sessionProvider);
      if (session.role != UserRole.partner) {
        return (
          answer:
              'Subscription details are available for Sahayak accounts. Open the Sahayak profile and choose Subscription to review plan access.',
          categoryId: null,
        );
      }
      return (
        answer:
            'The available account API does not expose a paid subscription status. Open Profile > Subscription to review what the app currently offers.',
        categoryId: null,
      );
    }
    if (lower.contains('logout') ||
        lower.contains('log out') ||
        lower.contains('sign out')) {
      return (
        answer:
            'Open Profile, then Security & Privacy. Tap the Log Out button and confirm.',
        categoryId: null,
      );
    }
    if (lower.contains('change password')) {
      return (
        answer:
            'Open Profile > Security & Privacy > Change Password. If you cannot sign in, use Forgot Password? on the login screen.',
        categoryId: null,
      );
    }
    if (lower.contains('edit profile') ||
        lower.contains('change my profile') ||
        lower.contains('profile picture') ||
        lower.contains('profile photo')) {
      final isPartner = ref.read(sessionProvider).role == UserRole.partner;
      return (
        answer: isPartner
            ? 'Open Profile and tap Edit Partner Profile to update your details or photo.'
            : 'Open Profile and tap Edit Profile to update your details or photo.',
        categoryId: null,
      );
    }
    if (lower.contains('support') ||
        lower.contains('contact') ||
        lower.contains('help')) {
      return (
        answer:
            'Open Profile and choose Help & Support to contact the Sahayak support team.',
        categoryId: null,
      );
    }
    if (lower.contains('saved address') ||
        lower.contains('home address') ||
        lower.contains('address')) {
      return (
        answer:
            'Open Profile > Edit Profile to review or update your saved address. You can also enter a different service address when creating a booking.',
        categoryId: null,
      );
    }
    if (lower.contains('upload document') ||
        lower.contains('identity document') ||
        lower.contains('worker registration')) {
      return (
        answer:
            'For Sahayak registration, complete the Personal and Professional steps, upload the requested identity document, and submit your profile for review.',
        categoryId: null,
      );
    }
    if (lower.contains('invoice')) {
      return (
        answer:
            'Open a completed booking and choose Download invoice (PDF) to view its invoice.',
        categoryId: null,
      );
    }
    if (lower.contains('coupon') ||
        lower.contains('offer') ||
        lower.contains('referral') ||
        lower.contains('wallet')) {
      return (
        answer:
            'I cannot find an active coupons, referral, or wallet feature in the app right now. Check the app’s current Home and Profile screens for features available to your account.',
        categoryId: null,
      );
    }
    if (lower.contains('privacy policy') ||
        lower.contains('terms and conditions') ||
        lower.contains('terms of service')) {
      return (
        answer:
            'Open Profile > Privacy, Terms & Policies to read the current policies.',
        categoryId: null,
      );
    }
    if (lower.contains('buy') ||
        lower.contains('purchase') ||
        lower.contains('subscription page')) {
      return (
        answer:
            'As a Sahayak, open Profile > Subscription to review available plans and continue through the in-app payment flow. The app will confirm when a payment succeeds.',
        categoryId: null,
      );
    }
    if (lower.contains('booking') || lower.contains('bookings')) {
      final isPartner = ref.read(sessionProvider).role == UserRole.partner;
      return (
        answer: isPartner
            ? 'Tap Bookings in the bottom menu to see and manage your booking requests.'
            : 'Tap Bookings in the bottom menu to view and manage your bookings.',
        categoryId: null,
      );
    }
    if (lower.contains('settings')) {
      return (
        answer:
            'Open Profile to find account, security, language, and app settings.',
        categoryId: null,
      );
    }
    if (lower.contains('verified') ||
        lower.contains('verification') ||
        lower.contains('become a sahayak')) {
      return (
        answer:
            'Complete your Sahayak profile and submit the requested verification details. You can check approval status from your Sahayak profile.',
        categoryId: null,
      );
    }
    if (lower.contains('receive booking') ||
        lower.contains('get booking') ||
        lower.contains('get jobs')) {
      return (
        answer:
            'Complete your profile, set your service categories and working hours, and keep your Sahayak account available to receive nearby requests.',
        categoryId: null,
      );
    }
    if (lower.contains('what is sahayak') ||
        lower.contains('how does sahayak work')) {
      return (
        answer:
            'Sahayak connects customers with local service professionals. Customers can find and book help; Sahayaks can manage requests and work from the app.',
        categoryId: null,
      );
    }
    if (lower.contains('how') &&
        (lower.contains('book') || lower.contains('booking'))) {
      return (
        answer:
            'To book a Sahayak: open Search, choose a service, open a Sahayak profile, select the service price, choose Saved/Current location, pick date and time, review details, then confirm. You can track and cancel bookings from My Bookings.',
        categoryId: null,
      );
    }
    if (lower.contains('live job') ||
        lower.contains('post work') ||
        lower.contains('find job')) {
      return (
        answer:
            'Open Live Work from the Home card. Find Work shows opportunities. Post Work lets any signed-in Customer or Sahayak publish work. Fill work, worker, payment, location, and preview details, then publish.',
        categoryId: null,
      );
    }
    if (lower.contains('forgot password') ||
        lower.contains('password reset') ||
        lower.contains('login')) {
      return (
        answer:
            'To sign in, choose Login as User or Login as Sahayak and use your registered email or mobile number with your password. If you forgot it, tap Forgot Password? and verify your registered mobile using OTP.',
        categoryId: null,
      );
    }
    if (lower.contains('otp') ||
        lower.contains('one-time password') ||
        lower.contains('verification code')) {
      return (
        answer:
            'Enter the SMS verification code only in the verification screen. For an active booking, the customer can view the start or completion OTP in that booking’s details and share it with the Sahayak only at the requested service step.',
        categoryId: null,
      );
    }
    if (lower.contains('gas smell') ||
        lower.contains('smell gas') ||
        lower.contains('gas leak')) {
      return (
        answer:
            'Leave the area immediately. Do not light a flame or operate electrical switches. If it is safe to do so, close the gas valve from outside the affected area; contact emergency services or the gas provider from a safe location. Book a Sahayak only after the immediate danger has passed.',
        categoryId: null,
      );
    }
    if (lower.contains('electric shock') ||
        lower.contains('someone got shocked')) {
      return (
        answer:
            'Do not touch the person or equipment while power may still be on. Switch off power at the breaker only if you can do so safely, then contact emergency services. Do not attempt electrical repairs yourself.',
        categoryId: null,
      );
    }
    if (lower.contains('washing machine') ||
        lower.contains('refrigerator') ||
        lower.contains('fridge') ||
        lower.contains('microwave') ||
        lower.contains('water purifier') ||
        lower.contains('geyser') ||
        lower.contains('appliance')) {
      return (
        answer:
            'If it is safe, switch the appliance off and unplug it. If there is smoke, a burning smell, sparks, or electric shock, keep away and switch power off at the breaker only if safe. Do not open the appliance; I suggest an Appliances Sahayak.',
        categoryId: 'appliances',
      );
    }
    if (lower.contains('tap') ||
        lower.contains('pipe') ||
        lower.contains('water') ||
        lower.contains('plumb') ||
        lower.contains('drain') ||
        lower.contains('leak')) {
      return (
        answer:
            'Turn off the nearby valve and place a bucket below the leak. Do not tighten cracked fittings; they may break further. I suggest a Plumber for a safe inspection.',
        categoryId: 'plumber',
      );
    }
    if (lower.contains('fan') ||
        lower.contains('wire') ||
        lower.contains('switch') ||
        lower.contains('electric') ||
        lower.contains('power')) {
      return (
        answer:
            'Switch off the main power before touching the fan, switch, socket, or wire. Do not open damaged electrical parts yourself. I suggest an Electrician.',
        categoryId: 'electrician',
      );
    }
    if (lower.contains('ac') ||
        lower.contains('cool') ||
        lower.contains('cooling')) {
      return (
        answer:
            'First check the power supply and clean the visible filter. Do not open internal AC parts without power isolation. I suggest an AC Repair Sahayak.',
        categoryId: 'ac-repair',
      );
    }
    if (lower.contains('clean') ||
        lower.contains('room') ||
        lower.contains('wash')) {
      return (
        answer:
            'Keep the room ventilated and avoid mixing cleaning chemicals. Remove loose dust first; a Cleaner can handle deep cleaning safely.',
        categoryId: 'cleaner',
      );
    }
    if (lower.contains('paint') || lower.contains('wall')) {
      return (
        answer:
            'Do not paint over damp or mold-covered walls until the moisture source is fixed. I suggest a Painter after the wall is dry.',
        categoryId: 'painter',
      );
    }
    if (lower.contains('tutor') ||
        lower.contains('teacher') ||
        lower.contains('tuition')) {
      return (
        answer:
            'Tell me the subject and age group, and I can help you find a suitable tutor through Sahayak.',
        categoryId: 'tutor',
      );
    }
    if (lower.contains('beauty') ||
        lower.contains('salon') ||
        lower.contains('makeup')) {
      return (
        answer:
            'Please check Browse Categories for the services currently available in your area. I do not see a confirmed Beauty category in the app catalogue, so I will not send you to an unverified listing.',
        categoryId: null,
      );
    }
    if (lower.contains('driver') || lower.contains('driving')) {
      return (
        answer:
            'Tell me the trip timing and pickup area, and I can help you find a driver through Sahayak.',
        categoryId: 'driver',
      );
    }
    if (lower.contains('door') ||
        lower.contains('wood') ||
        lower.contains('furniture')) {
      return (
        answer:
            'Avoid forcing a jammed door or moving heavy furniture. I suggest a Carpenter to check the hinges, lock, or damaged wood.',
        categoryId: 'carpenter',
      );
    }
    if (lower.contains('babysit') ||
        lower.contains('baby sitter') ||
        lower.contains('child care') ||
        lower.contains('newborn care')) {
      return (
        answer:
            'Tell me the child’s age, the care hours, and the area you need help in. I can help you browse Sahayak babysitting services.',
        categoryId: 'babysitter',
      );
    }
    if (lower.contains('garden') ||
        lower.contains('gardener') ||
        lower.contains('lawn') ||
        lower.contains('plant disease')) {
      return (
        answer:
            'Keep children and pets away from powered garden tools and chemicals. Tell me whether you need lawn care, trimming, or help with a plant, and I can suggest a Sahayak Gardener.',
        categoryId: 'gardener',
      );
    }
    if (lower.contains('mechanic') ||
        lower.contains('vehicle') ||
        lower.contains('car won') ||
        lower.contains('flat tyre') ||
        lower.contains('flat tire') ||
        lower.contains('puncture') ||
        lower.contains('brake problem')) {
      return (
        answer:
            'If your vehicle is on the road, move to a safe place away from traffic and use hazard lights if safe. Do not attempt roadside repairs in traffic. I can help you browse Sahayak Mechanics.',
        categoryId: 'mechanic',
      );
    }
    if (lower.contains('pest') ||
        lower.contains('cockroach') ||
        lower.contains('termite') ||
        lower.contains('bed bug') ||
        lower.contains('rodent')) {
      return (
        answer:
            'Keep children and pets away from the affected area, and do not mix or apply chemicals unless the label says it is safe. I suggest a Sahayak Pest Control service.',
        categoryId: 'pest-control',
      );
    }
    if (lower.contains('security guard') ||
        lower.contains('night guard') ||
        lower.contains('event security')) {
      return (
        answer:
            'Tell me the area, dates, and hours you need covered. I can help you browse Sahayak Security services.',
        categoryId: 'security',
      );
    }
    if (lower.contains('tailor') ||
        lower.contains('stitching') ||
        lower.contains('alteration') ||
        lower.contains('clothes repair')) {
      return (
        answer:
            'Tell me what garment needs stitching or alteration, and I can help you browse Sahayak Tailors.',
        categoryId: 'tailor',
      );
    }

    if (_attachment != null) {
      return (
        answer:
            'I cannot inspect the attachment in this chat. Please describe the issue; avoid operating damaged electrical, gas, or heavy equipment until a professional checks it.',
        categoryId: null,
      );
    }
    return (
      answer:
          'Please describe which part is affected and what changed. I can suggest the safest next step and the right Sahayak category.',
      categoryId: null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final nearby =
        ref.watch(sahayaksProvider(null)).valueOrNull ?? const <Sahayak>[];
    final suggestions = nearby
        .where(
          (sahayak) => _categoryId == null || sahayak.categoryId == _categoryId,
        )
        .take(3)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        toolbarHeight: 72,
        backgroundColor: AppColors.bg,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              final session = ref.read(sessionProvider);
              context.go(
                session.isGuest
                    ? '/g/home'
                    : session.role == UserRole.partner
                    ? '/p/home'
                    : '/home',
              );
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Row(
          children: [
            AnimatedBuilder(
              animation: Listenable.merge([
                _idleController,
                _blinkController,
                _danceController,
              ]),
              builder: (context, child) {
                final phase = _blinkController.value;
                final blink =
                    (1 - ((phase - 0.5).abs() / 0.035).clamp(0.0, 1.0))
                        .toDouble();
                return RajuMascot(
                  phase: _idleController.value,
                  blink: blink,
                  waving: _avatarWaving,
                  listening: _listening || _thinking,
                  speaking: _avatarSpeaking,
                  smiling: _avatarSmiling,
                  sleeping: _avatarSleeping,
                  dancing: _avatarDancing,
                  dancePhase: _danceController.value,
                  onTap: _danceRaju,
                );
              },
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Raju',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Sahayak AI',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
              itemCount: _messages.length + (_thinking ? 1 : 0),
              itemBuilder: (context, index) {
                if (_thinking && index == _messages.length) {
                  return const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.only(right: 72, bottom: 10),
                      child: SoftCard(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Text('Raju is checking...', style: AppText.caption),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                final message = _messages[index];
                return Align(
                  alignment: message.isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: message.isUser
                        ? CrossAxisAlignment.end
                        : CrossAxisAlignment.start,
                    children: [
                      Container(
                        constraints: const BoxConstraints(maxWidth: 340),
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: message.isUser
                              ? AppColors.primary
                              : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(18),
                            topRight: const Radius.circular(18),
                            bottomLeft: Radius.circular(
                              message.isUser ? 18 : 5,
                            ),
                            bottomRight: Radius.circular(
                              message.isUser ? 5 : 18,
                            ),
                          ),
                          border: message.isUser
                              ? null
                              : Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (message.imageBytes != null) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.memory(
                                  message.imageBytes!,
                                  width: 250,
                                  height: 180,
                                  fit: BoxFit.cover,
                                  gaplessPlayback: true,
                                  errorBuilder: (_, __, ___) => const SizedBox(
                                    width: 250,
                                    height: 180,
                                    child: Center(
                                      child: Text('Image preview unavailable'),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                            Text(
                              message.text,
                              style: TextStyle(
                                color: message.isUser
                                    ? Colors.white
                                    : AppColors.text,
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (message.actionRoute != null &&
                          message.actionLabel != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TextButton.icon(
                            onPressed: () => context.push(message.actionRoute!),
                            icon: const Icon(Icons.arrow_forward_rounded),
                            label: Text(message.actionLabel!),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (_messages.length == 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final prompt in const [
                    'How do I book a Sahayak?',
                    'How does Live Work work?',
                    'Where is Logout?',
                    'How do I contact support?',
                    'How do I edit my profile?',
                    'How do I receive bookings?',
                    'Fan is not working',
                    'Tap is leaking',
                  ])
                    ActionChip(
                      label: Text(prompt),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.border),
                      onPressed: () => _usePrompt(prompt),
                    ),
                ],
              ),
            ),
          if (_categoryId != null && suggestions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SizedBox(
                height: 86,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: suggestions.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final sahayak = suggestions[index];
                    return SizedBox(
                      width: 250,
                      child: SoftCard(
                        padding: const EdgeInsets.all(10),
                        onTap: () => context.push('/sahayak/${sahayak.id}'),
                        child: Row(
                          children: [
                            AvatarCircle(name: sahayak.name, size: 42),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sahayak.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.title.copyWith(fontSize: 12),
                                  ),
                                  Text(
                                    '${sahayak.rating} ★ · ${sahayak.distanceLabel}',
                                    style: AppText.caption,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Add photo',
                    onPressed: () =>
                        _pick(source: ImageSource.gallery, video: false),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    color: AppColors.primary,
                  ),
                  IconButton(
                    tooltip: 'Add video',
                    onPressed: () =>
                        _pick(source: ImageSource.gallery, video: true),
                    icon: const Icon(Icons.videocam_outlined),
                    color: AppColors.primary,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLines: 4,
                      minLines: 1,
                      textInputAction: TextInputAction.send,
                      onChanged: (value) {
                        final listening = value.trim().isNotEmpty;
                        if (_listening != listening) {
                          setState(() => _listening = listening);
                        }
                        _wakeRaju();
                      },
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: _attachment == null
                            ? 'Message Raju'
                            : 'Attachment ready',
                        filled: true,
                        fillColor: AppColors.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  CircleIconButton(
                    icon: Icons.send_rounded,
                    fg: Colors.white,
                    bg: AppColors.primary,
                    onTap: _thinking ? null : _send,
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
