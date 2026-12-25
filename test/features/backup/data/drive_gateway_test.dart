import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:hishab/features/backup/data/drive_gateway.dart';

/// Google's sign-in on the phone, with nobody it can sign in by itself.
class _SignIn extends GoogleSignInPlatform {
  final asked = <AuthorizationRequestDetails>[];
  int windows = 0;

  @override
  Future<void> init(InitParameters params) async {}

  @override
  Future<AuthenticationResults?>? attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) async {
    windows++;
    return null;
  }

  @override
  bool supportsAuthenticate() => true;

  @override
  Future<AuthenticationResults> authenticate(AuthenticateParameters params) {
    windows++;
    throw const GoogleSignInException(code: GoogleSignInExceptionCode.canceled);
  }

  @override
  bool authorizationRequiresUserInteraction() => false;

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async {
    asked.add(params.request);
    return null;
  }

  @override
  Future<ServerAuthorizationTokenData?> serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters params,
  ) async => null;

  @override
  Future<void> signOut(SignOutParams params) async {}

  @override
  Future<void> disconnect(DisconnectParams params) async {}
}

void main() {
  test('saving and reading never open a sign-in window', () async {
    final google = _SignIn();
    GoogleSignInPlatform.instance = google;
    final gateway = GoogleDriveGateway();
    final needsSignIn = throwsA(
      isA<DriveException>().having(
        (error) => error.problem,
        'problem',
        DriveProblem.needsSignIn,
      ),
    );

    await expectLater(
      gateway.upload('a.json', Uint8List(1), account: 'me@example.com'),
      needsSignIn,
    );
    await expectLater(
      gateway.download('a.json', account: 'me@example.com'),
      needsSignIn,
    );

    expect(google.windows, 0);
    expect(google.asked, hasLength(2));
    for (final request in google.asked) {
      expect(request.email, 'me@example.com');
      expect(request.promptIfUnauthorized, isFalse);
      expect(request.scopes, [driveScope]);
    }
  });
}
