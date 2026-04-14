import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import 'package:flutter_highlight/themes/atom-one-light.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../services/export_service.dart';
import '_frame_picker_panel.dart';

class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});

  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen> {
  final _urlController = TextEditingController();
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    _nameController.text = provider.screenName;
  }

  @override
  void dispose() {
    _urlController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final screenWidth = MediaQuery.of(context).size.width;
    final isNarrow = screenWidth < 900;

    if (!provider.isConfigured) {
      return _NotConfiguredBanner();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Generator'),
        centerTitle: false,
        actions: [
          if (provider.hasCode) ...[
            IconButton(
              icon: const Icon(Icons.copy),
              tooltip: 'Copy to Clipboard',
              onPressed: () => _copyCode(context, provider.generatedCode),
            ),
            IconButton(
              icon: const Icon(Icons.save_alt),
              tooltip: 'Export to File',
              onPressed: () => _exportToFile(context, provider),
            ),
          ],
        ],
      ),
      body: isNarrow
          ? _NarrowLayout(
              urlController: _urlController,
              nameController: _nameController,
            )
          : _WideLayout(
              urlController: _urlController,
              nameController: _nameController,
            ),
    );
  }

  Future<void> _copyCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code copied to clipboard')),
      );
    }
  }

  Future<void> _exportToFile(BuildContext context, AppProvider provider) async {
    final service = ExportService();
    final fileName = '${provider.screenName.toLowerCase().replaceAll(' ', '_')}_screen.dart';
    final success = await service.saveToFile(
      code: provider.generatedCode,
      suggestedFileName: fileName,
      context: context,
    );
    if (context.mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File saved successfully')),
      );
    }
  }
}

// ─── Layouts ───────────────────────────────────────────────────────────────

class _WideLayout extends StatelessWidget {
  final TextEditingController urlController;
  final TextEditingController nameController;

  const _WideLayout({required this.urlController, required this.nameController});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 340,
          child: _LeftPanel(urlController: urlController, nameController: nameController),
        ),
        const VerticalDivider(width: 1),
        const Expanded(child: _CodePanel()),
      ],
    );
  }
}

class _NarrowLayout extends StatelessWidget {
  final TextEditingController urlController;
  final TextEditingController nameController;

  const _NarrowLayout({required this.urlController, required this.nameController});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(tabs: [Tab(text: 'Configure'), Tab(text: 'Code')]),
          Expanded(
            child: TabBarView(
              children: [
                _LeftPanel(urlController: urlController, nameController: nameController),
                const _CodePanel(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Left Config Panel ─────────────────────────────────────────────────────

class _LeftPanel extends StatelessWidget {
  final TextEditingController urlController;
  final TextEditingController nameController;

  const _LeftPanel({required this.urlController, required this.nameController});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Figma Source', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          TextField(
            controller: urlController,
            decoration: const InputDecoration(
              labelText: 'Figma Frame URL',
              hintText: 'https://www.figma.com/design/...',
              prefixIcon: Icon(Icons.link),
            ),
            onChanged: provider.setFigmaUrl,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            icon: provider.state == GenerationState.loadingFile
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.cloud_download, size: 18),
            label: const Text('Load File'),
            onPressed: provider.state == GenerationState.loadingFile ? null : provider.loadFile,
          ),
          const SizedBox(height: 20),
          if (provider.pages.isNotEmpty) ...[
            Text('Select Frame', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            FramePickerPanel(pages: provider.pages),
            const SizedBox(height: 20),
          ],
          Text('Screen Name', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Widget Class Name',
              hintText: 'HomeScreen → HomeScreenScreen',
            ),
            onChanged: provider.setScreenName,
          ),
          const SizedBox(height: 20),
          _ShellSummary(),
          const SizedBox(height: 16),
          if (provider.state == GenerationState.error)
            _ErrorBanner(message: provider.errorMessage),
          FilledButton.icon(
            icon: provider.state == GenerationState.loadingNode ||
                    provider.state == GenerationState.generating
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.code, size: 18),
            label: const Text('Generate Code'),
            onPressed: provider.selectedNodeId == null ||
                    provider.state == GenerationState.loadingNode ||
                    provider.state == GenerationState.generating
                ? null
                : provider.generateCode,
          ),
        ],
      ),
    );
  }
}

class _ShellSummary extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppProvider>().shellConfig;
    final theme = Theme.of(context);

    final parts = <String>[];
    if (config.hasAppBar) parts.add('AppBar');
    if (config.hasBottomNav) parts.add('BottomNav');
    if (config.hasDrawer) parts.add('Drawer');
    if (config.hasFab) parts.add('FAB');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Shell (excluded from output)', style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          )),
          const SizedBox(height: 4),
          Text(
            parts.isEmpty ? 'None configured' : parts.join(' · '),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            'Responsive: ${config.responsiveStrategy}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: theme.colorScheme.onErrorContainer, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(message, style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onErrorContainer,
            )),
          ),
        ],
      ),
    );
  }
}

// ─── Code Preview Panel ────────────────────────────────────────────────────

class _CodePanel extends StatelessWidget {
  const _CodePanel();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (provider.state == GenerationState.generating ||
        provider.state == GenerationState.loadingNode) {
      return const Center(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Generating code...'),
        ],
      ));
    }

    if (!provider.hasCode) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.code_off, size: 64, color: theme.colorScheme.outlineVariant),
            const SizedBox(height: 16),
            Text('No code generated yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Load a Figma file, select a frame, then tap Generate Code',
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: theme.colorScheme.surfaceContainerHighest,
          child: Row(
            children: [
              Text(
                '${provider.screenName.toLowerCase().replaceAll(' ', '_')}_screen.dart',
                style: theme.textTheme.labelMedium?.copyWith(fontFamily: 'monospace'),
              ),
              const Spacer(),
              TextButton.icon(
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Clear'),
                onPressed: provider.clearCode,
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: HighlightView(
              provider.generatedCode,
              language: 'dart',
              theme: isDark ? atomOneDarkTheme : atomOneLightTheme,
              padding: const EdgeInsets.all(16),
              textStyle: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }
}

class _NotConfiguredBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.key_off, size: 64, color: theme.colorScheme.outlineVariant),
          const SizedBox(height: 16),
          Text('Figma token not configured', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Go to Settings and add your Figma Personal Access Token to get started.',
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
