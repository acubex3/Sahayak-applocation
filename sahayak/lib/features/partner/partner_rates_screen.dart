import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_endpoints.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/providers.dart';
import '../booking/booking_widgets.dart';

class _Rate {
  const _Rate(this.title, this.subtitle, this.price, this.id);
  factory _Rate.fromJson(Map<String, dynamic> json) => _Rate(
    json['title'] as String,
    json['subtitle'] as String,
    (json['price'] as num).toInt(),
    json['id'] as String?,
  );
  final String title;
  final String subtitle;
  final int price;
  final String? id;
}

class _Rates {
  const _Rates(this.approved, this.pending);
  final List<_Rate> approved;
  final List<_Rate> pending;
}

final _ratesProvider = FutureProvider.autoDispose<_Rates>((ref) async {
  ref.watch(sessionProvider.select((session) => session.id));
  final response = await ref.read(apiClientProvider).get(ApiEndpoints.myRates);
  final data = response['data'] as Map<String, dynamic>;
  List<_Rate> parse(String key) => [
    for (final item in data[key] as List)
      _Rate.fromJson(item as Map<String, dynamic>),
  ];
  return _Rates(parse('approved'), parse('pending'));
});

class PartnerRatesScreen extends ConsumerStatefulWidget {
  const PartnerRatesScreen({super.key});
  @override
  ConsumerState<PartnerRatesScreen> createState() => _PartnerRatesScreenState();
}

class _PartnerRatesScreenState extends ConsumerState<PartnerRatesScreen> {
  bool _saving = false;

  Future<void> _approve(_Rate rate) async {
    if (_saving) return;
    setState(() => _saving = true);
    final success = await runBookingAction(context, () async {
      await ref.read(apiClientProvider).post(ApiEndpoints.acceptRate(rate.id!));
      ref.invalidate(_ratesProvider);
    }, success: 'Service price approved.');
    if (!mounted) return;
    setState(() => _saving = false);
    if (!success) ref.invalidate(_ratesProvider);
  }

  Future<void> _updatePrice(_Rate rate) async {
    if (_saving) return;
    final controller = TextEditingController(text: '${rate.price}');
    final price = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update price: ${rate.title}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(prefixText: '₹ ', labelText: 'Your price'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value == null || value < 0 || value > 50000) return;
              Navigator.pop(ctx, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (price == null || !mounted) return;
    setState(() => _saving = true);
    await runBookingAction(context, () async {
      await ref.read(apiClientProvider).post(ApiEndpoints.myRates, body: {
        'title': rate.title,
        'subtitle': rate.subtitle,
        'price': price,
      });
      ref.invalidate(_ratesProvider);
    }, success: 'Service price updated.');
    if (!mounted) return;
    setState(() => _saving = false);
    ref.invalidate(_ratesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final rates = ref.watch(_ratesProvider);
    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(title: 'Services & prices', fallback: '/p/profile'),
          AsyncBody<_Rates>(
            value: rates,
            onRetry: () => ref.invalidate(_ratesProvider),
            builder: (data) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader('Awaiting your approval'),
                if (data.pending.isEmpty)
                  const Text('No pending price proposals.', style: AppText.caption),
                for (final rate in data.pending)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SoftCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rate.title, style: AppText.title),
                          if (rate.subtitle.isNotEmpty) Text(rate.subtitle),
                          Text(rupees(rate.price), style: AppText.mono(size: 14)),
                          const SizedBox(height: 8),
                          AppButton(
                            label: 'Approve service price',
                            onPressed: _saving ? null : () => _approve(rate),
                          ),
                          TextButton(
                            onPressed: _saving ? null : () => _updatePrice(rate),
                            child: const Text('Update price'),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SectionHeader('Approved services'),
                if (data.approved.isEmpty)
                  const Text('No approved services yet.', style: AppText.caption),
                for (final rate in data.approved)
                  ListTile(title: Text(rate.title), subtitle: Text(rate.subtitle),
                      trailing: TextButton(
                        onPressed: _saving ? null : () => _updatePrice(rate),
                        child: Text('${rupees(rate.price)}  Edit'),
                      )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
