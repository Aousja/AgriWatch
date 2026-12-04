import 'package:flutter/material.dart';
import 'app_design.dart';

/// Guards user-initiated Back. Successful saves may still pop with a result.
class UnsavedChangesGuard extends StatefulWidget {
  const UnsavedChangesGuard({
    super.key,
    required this.hasChanges,
    required this.child,
    this.busy = false,
  });
  final bool Function() hasChanges;
  final bool busy;
  final Widget child;

  @override
  State<UnsavedChangesGuard> createState() => _UnsavedChangesGuardState();
}

class _UnsavedChangesGuardState extends State<UnsavedChangesGuard> {
  bool _asking = false;

  Future<void> _back(bool didPop, Object? result) async {
    if (didPop || widget.busy || _asking) return;
    if (!widget.hasChanges()) {
      Navigator.of(context).pop(result);
      return;
    }
    _asking = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          AppCopy.text(
            'Discard unsaved changes?',
            'غیر محفوظ تبدیلیاں ختم کریں؟',
          ),
        ),
        content: Text(
          AppCopy.text(
            'Your changes have not been saved.',
            'آپ کی تبدیلیاں محفوظ نہیں ہوئیں۔',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppCopy.text('Keep editing', 'ترمیم جاری رکھیں')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppCopy.text('Discard', 'ختم کریں')),
          ),
        ],
      ),
    );
    _asking = false;
    if (mounted && discard == true && !widget.busy) {
      Navigator.of(context).pop(result);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: false,
    onPopInvokedWithResult: _back,
    child: widget.child,
  );
}
