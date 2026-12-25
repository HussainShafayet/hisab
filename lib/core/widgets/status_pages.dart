import 'package:flutter/material.dart';
import 'package:hishab/core/widgets/state_views.dart';

/// A whole page that waits for its data.
class LoadingPage extends StatelessWidget {
  const LoadingPage({this.title, super.key});

  final Widget? title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: title),
    body: const LoadingView(),
  );
}

/// A whole page that says what went wrong, or that its item is gone.
class ErrorPage extends StatelessWidget {
  const ErrorPage({required this.message, this.title, this.onRetry, super.key});

  final String message;
  final Widget? title;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: title),
    body: ErrorView(message: message, onRetry: onRetry),
  );
}
