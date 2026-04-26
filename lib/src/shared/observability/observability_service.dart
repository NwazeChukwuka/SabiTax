import 'package:mixpanel_flutter/mixpanel_flutter.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

class ObservabilityService {
  static Mixpanel? _mixpanel;

  static Future<void> initialize({
    required String mixpanelToken,
    required String environment,
  }) async {
    if (mixpanelToken.isNotEmpty) {
      _mixpanel = await Mixpanel.init(
        mixpanelToken,
        trackAutomaticEvents: true,
      );
      _mixpanel?.registerSuperProperties({'environment': environment});
      _mixpanel?.track('app_boot');
    }
  }

  static Future<void> trackEvent(
    String name, {
    Map<String, dynamic>? props,
  }) async {
    _mixpanel?.track(name, properties: props);
  }

  static Future<void> captureError(
    Object error,
    StackTrace stackTrace,
  ) async {
    await Sentry.captureException(
      error,
      stackTrace: stackTrace,
    );
  }
}
