import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../database/database_helper.dart';
import '../models/disease_model.dart';
import '../providers/auth_provider.dart';
import '../repositories/chat_repository.dart';
import '../repositories/diagnosis_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

class DiseaseDiagnosticScreen extends StatefulWidget {
  const DiseaseDiagnosticScreen({super.key});

  @override
  State<DiseaseDiagnosticScreen> createState() => _DiseaseDiagnosticScreenState();
}

class _DiseaseDiagnosticScreenState extends State<DiseaseDiagnosticScreen> {
  final DiagnosisRepository _diagnosisRepository = DiagnosisRepository();
  final ChatRepository _chatRepository = ChatRepository();
  final TextEditingController _notesController = TextEditingController();

  List<Symptom> _allSymptoms = [];
  final Set<int> _selectedSymptomIds = {};
  List<DiagnosisMatch> _matches = [];

  bool _isLoading = true;
  bool _hasSearched = false;
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    _loadSymptoms();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadSymptoms() async {
    try {
      final symptoms = await _diagnosisRepository.getAllSymptoms();
      if (mounted) {
        setState(() {
          _allSymptoms = symptoms;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading symptoms: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _runDiagnosis() async {
    if (_selectedSymptomIds.isEmpty) return;
    setState(() => _isLoading = true);

    try {
      final results = await _diagnosisRepository.diagnoseWithScores(_selectedSymptomIds.toList());
      if (mounted) {
        setState(() {
          _matches = results;
          _hasSearched = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error running diagnosis: $e');
      if (mounted) {
        setState(() {
          _hasSearched = true;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (pickedFile != null && mounted) {
      setState(() => _selectedImage = File(pickedFile.path));
    }
  }

  Future<void> _forwardToVet() async {
    final desc = _notesController.text.trim();
    if (desc.isEmpty && _selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a short description or attach a photo to send to the vet.'),
          backgroundColor: AppColors.accentAmber,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final farmerId = authProvider.currentUser?.id ?? DatabaseHelper.demoFarmerId;

      final selectedNames = _allSymptoms
          .where((s) => s.id != null && _selectedSymptomIds.contains(s.id))
          .map((s) => s.name)
          .join(', ');

      final messageText = [
        '[DISEASE REFERRAL]',
        if (selectedNames.isNotEmpty) 'Selected symptoms: $selectedNames',
        if (desc.isNotEmpty) 'Notes: $desc',
      ].join('\n');

      if (_selectedImage != null) {
        await _chatRepository.sendImageMessage(
          farmerId,
          _selectedImage!,
          caption: messageText,
        );
      } else {
        await _chatRepository.sendTextMessage(farmerId, messageText);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report sent to Vet Chat successfully.'),
            backgroundColor: AppColors.accentEmerald,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error forwarding to vet: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to send report. Please try again.'),
            backgroundColor: AppColors.accentDanger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Disease Diagnostics'),
      ),
      body: AppBackground(
        glowColor: AppColors.accentPurple,
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.accentPurple))
              : SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader(
                              title: 'Select Observed Symptoms',
                              subtitle: 'Pick every symptom visible on your fish or pond',
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _allSymptoms.map((symptom) {
                                final isSelected = symptom.id != null &&
                                    _selectedSymptomIds.contains(symptom.id!);
                                return FilterChip(
                                  label: Text(symptom.name),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    setState(() {
                                      if (symptom.id != null) {
                                        if (selected) {
                                          _selectedSymptomIds.add(symptom.id!);
                                        } else {
                                          _selectedSymptomIds.remove(symptom.id!);
                                        }
                                      }
                                      _hasSearched = false;
                                    });
                                  },
                                  selectedColor: AppColors.accentPurple.withValues(alpha: 0.4),
                                  checkmarkColor: Colors.white,
                                  side: BorderSide(
                                    color: isSelected ? AppColors.accentPurple : AppColors.border,
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton.icon(
                                onPressed: _selectedSymptomIds.isEmpty ? null : _runDiagnosis,
                                icon: const Icon(Icons.biotech_rounded, size: 20),
                                label: Text(
                                  _selectedSymptomIds.isEmpty
                                      ? 'Select symptoms to diagnose'
                                      : 'Diagnose (${_selectedSymptomIds.length} selected)',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accentPurple,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),

                      if (_hasSearched && _matches.isNotEmpty) ...[
                        const SectionHeader(
                          title: 'Possible Matches',
                          subtitle: 'Ranked by symptom overlap from the SQLite disease library',
                        ),
                        const SizedBox(height: 12),
                        ..._matches.map(_buildDiseaseCard),
                        const SizedBox(height: 8),
                        _buildReferralCard(
                          title: 'Need a second opinion?',
                          subtitle:
                              'Forward these symptoms and an optional photo directly to ${DatabaseHelper.demoVetName}.',
                        ),
                      ] else if (_hasSearched && _matches.isEmpty) ...[
                        _buildReferralCard(
                          title: 'No exact match found',
                          subtitle:
                              'Share extra details or a photo so a veterinarian can review your case.',
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildDiseaseCard(DiagnosisMatch match) {
    final disease = match.disease;
    final pct = (match.confidence * 100).round();
    final badgeColor = pct >= 60
        ? AppColors.accentDanger
        : pct >= 35
            ? AppColors.accentAmber
            : AppColors.accentCyan;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      borderColor: badgeColor.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.coronavirus_rounded, color: badgeColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      disease.name,
                      style: GoogleFonts.poppins(fontSize: 15.5, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    StatusPill(
                      label: '${match.matchedSymptoms}/${match.totalSymptoms} symptoms ($pct%)',
                      color: badgeColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (disease.description != null) ...[
            _buildDetailBlock('Overview', disease.description!, AppColors.textSecondary),
            const SizedBox(height: 10),
          ],
          if (disease.treatment != null) ...[
            _buildDetailBlock('Treatment', disease.treatment!, AppColors.accentEmerald),
            const SizedBox(height: 10),
          ],
          if (disease.prevention != null)
            _buildDetailBlock('Prevention', disease.prevention!, AppColors.accentCyan),
        ],
      ),
    );
  }

  Widget _buildDetailBlock(String label, String text, Color labelColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: labelColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          text,
          style: GoogleFonts.poppins(
            fontSize: 12.8,
            color: AppColors.textPrimary,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildReferralCard({required String title, required String subtitle}) {
    return GlassCard(
      borderColor: AppColors.accentAmber.withValues(alpha: 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.support_agent_rounded, color: AppColors.accentAmber, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Describe fish behavior, mortality, or recent water test results...',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickImage,
            icon: const Icon(Icons.add_a_photo_rounded, size: 18),
            label: Text(_selectedImage == null ? 'Attach Photo' : 'Photo Attached'),
            style: OutlinedButton.styleFrom(
              foregroundColor:
                  _selectedImage == null ? AppColors.textPrimary : AppColors.accentEmerald,
              side: BorderSide(
                color: _selectedImage == null ? AppColors.borderStrong : AppColors.accentEmerald,
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _forwardToVet,
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('Send Report to Vet'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentAmber,
                foregroundColor: const Color(0xFF1E1B18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
