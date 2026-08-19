import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../repositories/diagnosis_repository.dart';
import '../repositories/chat_repository.dart';
import '../models/disease_model.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';

class DiseaseDiagnosticScreen extends StatefulWidget {
  const DiseaseDiagnosticScreen({super.key});

  @override
  State<DiseaseDiagnosticScreen> createState() => _DiseaseDiagnosticScreenState();
}

class _DiseaseDiagnosticScreenState extends State<DiseaseDiagnosticScreen> {
  final DiagnosisRepository _diagnosisRepository = DiagnosisRepository();
  final ChatRepository _chatRepository = ChatRepository();
  
  List<Symptom> _allSymptoms = [];
  Set<int> _selectedSymptomIds = {};
  List<Disease> _diagnosisResults = [];
  
  bool _isLoading = true;
  bool _hasSearched = false;

  final TextEditingController _unknownSymptomController = TextEditingController();
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    _loadSymptoms();
  }

  Future<void> _loadSymptoms() async {
    try {
      final symptoms = await _diagnosisRepository.getAllSymptoms();
      setState(() {
        _allSymptoms = symptoms;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading symptoms: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _runDiagnosis() async {
    if (_selectedSymptomIds.isEmpty) return;
    
    setState(() => _isLoading = true);
    
    try {
      final results = await _diagnosisRepository.diagnoseBySymptoms(_selectedSymptomIds.toList());
      setState(() {
        _diagnosisResults = results;
        _hasSearched = true;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error running diagnosis: $e');
      setState(() {
        _hasSearched = true;
        _isLoading = false;
      });
    }
  }
  
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<void> _forwardToVet() async {
    final desc = _unknownSymptomController.text.trim();
    if (desc.isEmpty && _selectedImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a description or image to send to the vet.')),
      );
      return;
    }
    
    setState(() => _isLoading = true);
    
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final farmerId = authProvider.currentUser?.id ?? '00000000-0000-0000-0000-000000000000';
      
      final String prefix = '[DISEASE REFERRAL]\nSymptoms observed: ';
      final String messageText = desc.isNotEmpty ? '$prefix$desc' : '$prefix(See attached image)';
      
      // Send text message
      await _chatRepository.sendTextMessage(farmerId, messageText);
      
      // Send image if available
      if (_selectedImage != null) {
        await _chatRepository.sendImageMessage(farmerId, _selectedImage!);
      }
      
      if (mounted) {
        Navigator.pop(context); // Go back to dashboard
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 10),
                const Text('Report sent to Vet Chat successfully.'),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error forwarding to vet: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send report. Please try again later.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: Text(
          'Disease Diagnostics',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4)))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Symptoms',
                  style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap on all the symptoms you are observing in your fish or pond.',
                  style: GoogleFonts.poppins(fontSize: 14, color: Colors.white60),
                ),
                const SizedBox(height: 16),
                
                // Symptom Chips
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _allSymptoms.map((symptom) {
                    final isSelected = symptom.id != null && _selectedSymptomIds.contains(symptom.id!);
                    return FilterChip(
                      label: Text(symptom.name, style: GoogleFonts.poppins(
                        color: isSelected ? Colors.white : Colors.white70,
                      )),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            if (symptom.id != null) _selectedSymptomIds.add(symptom.id!);
                          } else {
                            if (symptom.id != null) _selectedSymptomIds.remove(symptom.id!);
                          }
                          _hasSearched = false;
                        });
                      },
                      backgroundColor: const Color(0xFF1E293B),
                      selectedColor: const Color(0xFF8B5CF6).withValues(alpha: 0.6),
                      checkmarkColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected ? const Color(0xFF8B5CF6) : Colors.white.withValues(alpha: 0.2),
                        )
                      ),
                    );
                  }).toList(),
                ),
                
                const SizedBox(height: 24),
                
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _selectedSymptomIds.isEmpty ? null : _runDiagnosis,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B5CF6),
                      disabledBackgroundColor: const Color(0xFF1E293B),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(
                      'Diagnose Now',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // Results Section
                if (_hasSearched && _diagnosisResults.isNotEmpty) ...[
                  Text(
                    'Possible Matches',
                    style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  ..._diagnosisResults.map((disease) => _buildDiseaseCard(disease)),
                ] else if (_hasSearched && _diagnosisResults.isEmpty) ...[
                  _buildNoMatchSection(),
                ]
              ],
            ),
          ),
    );
  }
  
  Widget _buildDiseaseCard(Disease disease) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.coronavirus_rounded, color: Color(0xFFEF4444)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  disease.name,
                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (disease.description != null) ...[
            Text('Description', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white70)),
            const SizedBox(height: 4),
            Text(disease.description!, style: GoogleFonts.poppins(fontSize: 13, color: Colors.white)),
            const SizedBox(height: 12),
          ],
          if (disease.treatment != null) ...[
            Text('Treatment', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF10B981))),
            const SizedBox(height: 4),
            Text(disease.treatment!, style: GoogleFonts.poppins(fontSize: 13, color: Colors.white)),
            const SizedBox(height: 12),
          ],
          if (disease.prevention != null) ...[
            Text('Prevention', style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: const Color(0xFF06B6D4))),
            const SizedBox(height: 4),
            Text(disease.prevention!, style: GoogleFonts.poppins(fontSize: 13, color: Colors.white)),
          ],
        ],
      ),
    );
  }
  
  Widget _buildNoMatchSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'No exact match found',
                  style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'We couldn\'t identify a common disease based on these symptoms. Please provide more details to consult with a veterinarian.',
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.white70),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _unknownSymptomController,
            maxLines: 3,
            style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Describe the symptoms, fish behavior, or water conditions...',
              hintStyle: GoogleFonts.poppins(color: Colors.white38),
              filled: true,
              fillColor: const Color(0xFF0F172A),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _pickImage,
            icon: const Icon(Icons.add_a_photo_rounded, size: 18),
            label: Text(_selectedImage == null ? 'Attach Photo' : 'Photo Attached', style: GoogleFonts.poppins()),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: BorderSide(color: _selectedImage == null ? Colors.white38 : const Color(0xFF10B981)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _forwardToVet,
              icon: const Icon(Icons.send_rounded, size: 18),
              label: Text('Send Report to Vet', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
