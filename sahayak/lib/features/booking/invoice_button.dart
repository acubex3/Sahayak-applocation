import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';

/// Downloads the server-generated PDF invoice for a completed booking and opens it.
class InvoiceButton extends ConsumerStatefulWidget {
  const InvoiceButton({super.key, required this.bookingId});

  final String bookingId;

  @override
  ConsumerState<InvoiceButton> createState() => _InvoiceButtonState();
}

class _InvoiceButtonState extends ConsumerState<InvoiceButton> {
  bool _busy = false;

  Future<void> _open() async {
    setState(() => _busy = true);
    try {
      final bytes = await ref
          .read(apiClientProvider)
          .getBytes(ApiEndpoints.bookingInvoice(widget.bookingId));
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/SAHAYAK-invoice-${widget.bookingId}.pdf');
      await file.writeAsBytes(bytes, flush: true);
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && mounted) {
        showToast(context, 'No PDF viewer found on this device.');
      }
    } on AppException catch (e) {
      if (mounted) showToast(context, e.message);
    } catch (_) {
      if (mounted) showToast(context, 'Could not open the invoice.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: _busy ? 'Preparing invoice...' : 'Download invoice (PDF)',
      icon: Icons.receipt_long_outlined,
      variant: AppButtonVariant.tonal,
      onPressed: _busy ? null : _open,
    );
  }
}
