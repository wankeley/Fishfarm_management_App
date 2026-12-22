import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../database/database_helper.dart';
import '../../models/pond_model.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/pond_repository.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class PondFormScreen extends StatefulWidget {
  final Pond? pond;

  const PondFormScreen({super.key, this.pond});

  @override
  State<PondFormScreen> createState() => _PondFormScreenState();
}

class _PondFormScreenState extends State<PondFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sizeController = TextEditingController();
  final _depthController = TextEditingController();
  final _locationController = TextEditingController();
  final PondRepository _pondRepository = PondRepository();

  PondType _selectedType = PondType.lined;
  bool _isLoading = false;

  bool get _isEditing => widget.pond != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      _nameController.text = widget.pond!.name;
      _sizeController.text = widget.pond!.size.toString();
      _depthController.text = widget.pond!.depth.toString();
      _locationController.text = widget.pond!.location;
      _selectedType = widget.pond!.type;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _sizeController.dispose();
    _depthController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _savePond() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final farmerId = authProvider.currentUser?.id ?? DatabaseHelper.demoFarmerId;

      final pond = Pond(
        id: widget.pond?.id,
        name: _nameController.text.trim(),
        size: double.parse(_sizeController.text.trim()),
        depth: double.parse(_depthController.text.trim()),
        location: _locationController.text.trim(),
        type: _selectedType,
        farmerId: farmerId,
        createdAt: widget.pond?.createdAt,
      );

      if (_isEditing) {
        await _pondRepository.updatePond(pond);
      } else {
        await _pondRepository.addPond(pond);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditing ? 'Pond updated successfully.' : 'New pond created successfully.'),
            backgroundColor: AppColors.accentEmerald,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AppColors.accentDanger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  IconData _getPondTypeIcon(PondType type) {
    return switch (type) {
      PondType.earthen => Icons.landscape_rounded,
      PondType.concrete => Icons.foundation_rounded,
      PondType.lined => Icons.layers_rounded,
      PondType.tank => Icons.water_drop_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(_isEditing ? 'Edit Pond Unit' : 'Create New Pond'),
      ),
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width > 500 ? 460 : double.infinity),
                child: GlassCard(
                  padding: const EdgeInsets.all(24),
                  borderRadius: 26,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.accentCyan.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.water_rounded,
                                color: AppColors.accentCyan,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isEditing ? 'Update Specification' : 'Pond Unit Details',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Dimensions & location stored in SQLite',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),

                        Text(
                          'Pond Type',
                          style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: PondType.values.map((type) {
                            final selected = _selectedType == type;
                            return ChoiceChip(
                              avatar: Icon(
                                _getPondTypeIcon(type),
                                size: 16,
                                color: selected ? AppColors.accentCyan : AppColors.textSecondary,
                              ),
                              label: Text(type.name.toUpperCase()),
                              selected: selected,
                              onSelected: (_) => setState(() => _selectedType = type),
                              selectedColor: AppColors.accentBlue.withValues(alpha: 0.35),
                              side: BorderSide(
                                color: selected ? AppColors.accentCyan : AppColors.border,
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),

                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Pond Name',
                            hintText: 'e.g. Main Tilapia Pond 1',
                            prefixIcon: Icon(Icons.drive_file_rename_outline_rounded),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Please enter pond name' : null,
                        ),
                        const SizedBox(height: 14),

                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _sizeController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Area (m²)',
                                  hintText: '450',
                                  prefixIcon: Icon(Icons.square_foot_rounded),
                                ),
                                validator: (v) {
                                  final parsed = double.tryParse(v?.trim() ?? '');
                                  if (parsed == null || parsed <= 0) return 'Enter > 0';
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _depthController,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Depth (m)',
                                  hintText: '1.5',
                                  prefixIcon: Icon(Icons.height_rounded),
                                ),
                                validator: (v) {
                                  final parsed = double.tryParse(v?.trim() ?? '');
                                  if (parsed == null || parsed <= 0) return 'Enter > 0';
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        TextFormField(
                          controller: _locationController,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _savePond(),
                          decoration: const InputDecoration(
                            labelText: 'Location / Sector',
                            hintText: 'e.g. North Sector A',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                          validator: (v) =>
                              (v == null || v.trim().isEmpty) ? 'Please enter location' : null,
                        ),
                        const SizedBox(height: 26),

                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _savePond,
                            icon: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_circle_rounded, size: 20),
                            label: Text(_isEditing ? 'Update Pond Unit' : 'Save Pond Unit'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
