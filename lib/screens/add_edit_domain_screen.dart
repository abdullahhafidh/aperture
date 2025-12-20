import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/domain_provider.dart';
import '../models/domain.dart';

class AddEditDomainScreen extends StatefulWidget {
  final Domain? domain;

  const AddEditDomainScreen({super.key, this.domain});

  @override
  State<AddEditDomainScreen> createState() => _AddEditDomainScreenState();
}

class _AddEditDomainScreenState extends State<AddEditDomainScreen> {
  final _formKey = GlobalKey<FormState>();
  final _domainController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.domain != null) {
      _domainController.text = widget.domain!.domain;
    }
  }

  @override
  void dispose() {
    _domainController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.domain == null ? 'Add Domain' : 'Edit Domain'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _domainController,
                decoration: const InputDecoration(
                  labelText: 'Domain',
                  hintText: 'e.g., api.example.com',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.domain),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a domain';
                  }
                  if (!_isValidDomain(value)) {
                    return 'Please enter a valid domain';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _saveDomain,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isValidDomain(String domain) {
    // Basic domain validation
    final domainRegex = RegExp(
      r'^([a-zA-Z0-9]([a-zA-Z0-9\-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}$',
    );
    return domainRegex.hasMatch(domain) || 
           domain.startsWith('http://') || 
           domain.startsWith('https://');
  }

  Future<void> _saveDomain() async {
    if (_formKey.currentState!.validate()) {
      final provider = context.read<DomainProvider>();
      
      try {
        if (widget.domain == null) {
          await provider.addDomain(_domainController.text.trim());
        } else {
          final updatedDomain = widget.domain!.copyWith(
            domain: _domainController.text.trim(),
          );
          await provider.updateDomain(updatedDomain);
        }

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                widget.domain == null
                    ? 'Domain added successfully'
                    : 'Domain updated successfully',
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}

