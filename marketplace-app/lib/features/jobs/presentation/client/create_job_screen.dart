import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../auth/domain/professions.dart';
import '../job_notifier.dart';

class CreateJobScreen extends ConsumerStatefulWidget {
  const CreateJobScreen({super.key});

  @override
  ConsumerState<CreateJobScreen> createState() => _CreateJobScreenState();
}

class _CreateJobScreenState extends ConsumerState<CreateJobScreen> {
  final _descCtrl    = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _priceCtrl   = TextEditingController();
  final _formKey     = GlobalKey<FormState>();

  String? _category;
  LatLng? _selectedLocation;
  bool    _locating = false;

  final _mapController = MapController();

  Future<void> _getCurrentLocation() async {
    setState(() => _locating = true);
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('Location services are disabled.');

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception('Location permissions are permanently denied.');
      }

      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 5),
      );

      final latlng = LatLng(position.latitude, position.longitude);
      setState(() => _selectedLocation = latlng);
      _mapController.move(latlng, 15.0);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Location request timed out or was denied. Please tap directly on the map.'), 
          backgroundColor: AppTheme.error,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      setState(() => _locating = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_category == null) {
      _showError('Please select a service category');
      return;
    }
    if (_selectedLocation == null) {
      _showError('Please set a location on the map');
      return;
    }

    final price = double.tryParse(_priceCtrl.text) ?? 0.0;
    if (price <= 0) {
      _showError('Please enter a valid amount');
      return;
    }

    final job = await ref.read(jobNotifierProvider.notifier).createJob(
      category:      _category!,
      description:   _descCtrl.text.trim(),
      longitude:     _selectedLocation!.longitude,
      latitude:      _selectedLocation!.latitude,
      addressLabel:  _addressCtrl.text.trim(),
      proposedPrice: price,
    );

    if (job != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Job broadcasted to nearby workers in real-time! 🚀'),
          backgroundColor: AppTheme.open,
          duration: Duration(seconds: 4),
        ),
      );
      context.pop();
    } else if (mounted) {
      _showError(ref.read(jobNotifierProvider).error ?? 'Failed to create job');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppTheme.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(jobNotifierProvider).isLoading;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('New Job Request'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Service Category ──────────────────────────────────
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'What do you need?',
                prefixIcon: const Icon(Icons.handyman_outlined, color: AppTheme.textMed),
                filled: true, fillColor: AppTheme.cardColor,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              dropdownColor: AppTheme.cardColor,
              initialValue: _category,
              items: Professions.all.map((p) => DropdownMenuItem(
                value: p.apiValue, child: Text('${p.icon}  ${p.displayName}'),
              )).toList(),
              onChanged: (v) => setState(() => _category = v),
            ),
            const SizedBox(height: 20),

            // ── Description ───────────────────────────────────────
            AppTextField(
              controller: _descCtrl,
              label: 'Describe the issue',
              hint: 'e.g. The kitchen sink pipe is leaking heavily...',
              maxLines: 4,
              validator: (v) =>
                  (v == null || v.trim().length < 10) ? 'Please provide more detail' : null,
            ),
            const SizedBox(height: 20),

            // ── Price ─────────────────────────────────────────────
            AppTextField(
              controller: _priceCtrl,
              label: 'Proposed Price (EGP)',
              hint: '150.00',
              icon: Icons.payments_outlined,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 20),

            // ── Map Location ──────────────────────────────────────
            AppTextField(
              controller: _addressCtrl,
              label: 'Address Label',
              hint: 'Building 4, Apt 12, Main St',
              icon: Icons.location_city_outlined,
            ),
            const SizedBox(height: 12),
            Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF3A3A5C)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      // Default Cairo if no location
                      initialCenter: _selectedLocation ?? const LatLng(30.0444, 31.2357),
                      initialZoom: 12.0,
                      onTap: (_, p) => setState(() => _selectedLocation = p),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.marketplace.app',
                      ),
                      if (_selectedLocation != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _selectedLocation!,
                              child: const Icon(
                                Icons.location_on, color: AppTheme.primary, size: 40,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  Positioned(
                    right: 8, bottom: 8,
                    child: FloatingActionButton.small(
                      backgroundColor: AppTheme.primary,
                      onPressed: _getCurrentLocation,
                      child: _locating
                          ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                          : const Icon(Icons.my_location_rounded, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap on the map to set the exact job location so nearby workers can find you.',
              style: TextStyle(color: AppTheme.textLow, fontSize: 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),

            AppButton(
              label: 'Broadcast to Nearby Workers',
              onPressed: _submit,
              isLoading: isLoading,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
