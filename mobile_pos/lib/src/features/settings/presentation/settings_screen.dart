import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';

import '../../../app/providers.dart';
import '../../../core/constants/app_constants.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _taxController = TextEditingController();

  @override
  void dispose() {
    _taxController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final syncState = ref.watch(syncControllerProvider);
    return FutureBuilder(
      future: ref.watch(settingsRepositoryProvider).load(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final settings = snapshot.data!;
        _taxController.text = settings.taxRate.toString();
        return ListView(
          children: <Widget>[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('POS Settings', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _taxController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Tax rate'),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('Dark mode'),
                      value: settings.darkMode,
                      onChanged: (value) async {
                        await ref.read(settingsRepositoryProvider).save(
                              settings.copyWith(darkMode: value),
                            );
                        if (mounted) {
                          setState(() {});
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () async {
                        await ref.read(settingsRepositoryProvider).save(
                              settings.copyWith(
                                taxRate: double.tryParse(_taxController.text) ?? settings.taxRate,
                              ),
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Settings saved')),
                        );
                      },
                      child: const Text('Save Settings'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Backup & Sync', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 16),
                    SelectableText(
                      'Backend API: ${AppConstants.apiBaseUrl}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    FutureBuilder<List<BluetoothDevice>>(
                      future: ref.read(receiptServiceProvider).bondedDevices,
                      builder: (context, printerSnapshot) {
                        final devices = printerSnapshot.data ?? <BluetoothDevice>[];
                        final namedDevices =
                            devices.where((device) => device.name != null).toList();
                        final printerNames =
                            namedDevices.map((device) => device.name!).toList();
                        return DropdownButtonFormField<String>(
                          initialValue: printerNames.contains(settings.bluetoothPrinterName)
                              ? settings.bluetoothPrinterName
                              : null,
                          items: namedDevices
                              .map(
                                (device) => DropdownMenuItem<String>(
                                  value: device.name!,
                                  child: Text(device.name!),
                                ),
                              )
                              .toList(),
                          onChanged: namedDevices.isEmpty
                              ? null
                              : (value) async {
                            final device = namedDevices.firstWhere(
                              (item) => item.name == value,
                            );
                            await ref.read(receiptServiceProvider).connect(device);
                            await ref.read(settingsRepositoryProvider).save(
                                  settings.copyWith(bluetoothPrinterName: value),
                                );
                            if (mounted) {
                              setState(() {});
                            }
                          },
                          decoration: const InputDecoration(labelText: 'Bluetooth printer'),
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final path = await ref.read(salesRepositoryProvider).exportBackup();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Backup saved to $path')),
                        );
                      },
                      icon: const Icon(Icons.save_alt),
                      label: const Text('Export Backup'),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final restored = await ref.read(salesRepositoryProvider).restoreBackup();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(restored ? 'Backup restored' : 'Restore cancelled'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.restore),
                      label: const Text('Restore Backup'),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: syncState.running
                          ? null
                          : () => ref.read(syncControllerProvider.notifier).syncNow(),
                      icon: const Icon(Icons.sync),
                      label: Text(syncState.message),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
