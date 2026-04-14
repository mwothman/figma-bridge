import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../services/figma_service.dart';

class FramePickerPanel extends StatelessWidget {
  final List<FigmaPage> pages;

  const FramePickerPanel({super.key, required this.pages});

  @override
  Widget build(BuildContext context) {
    if (pages.isEmpty) return const SizedBox.shrink();

    if (pages.length == 1) {
      return _FrameList(page: pages.first);
    }

    return ExpansionPanelList.radio(
      children: pages.map((page) {
        return ExpansionPanelRadio(
          value: page.id,
          headerBuilder: (context, isExpanded) => ListTile(
            title: Text(page.name, style: Theme.of(context).textTheme.titleSmall),
            dense: true,
          ),
          body: _FrameList(page: page),
        );
      }).toList(),
    );
  }
}

class _FrameList extends StatelessWidget {
  final FigmaPage page;

  const _FrameList({required this.page});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final theme = Theme.of(context);

    if (page.frames.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Text('No frames in this page', style: theme.textTheme.bodySmall),
      );
    }

    return Column(
      children: page.frames.map((frame) {
        final selected = provider.selectedNodeId == frame.id;
        return ListTile(
          dense: true,
          leading: Icon(
            Icons.crop_original,
            size: 18,
            color: selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
          ),
          title: Text(frame.name, style: theme.textTheme.bodySmall),
          selected: selected,
          selectedColor: theme.colorScheme.primary,
          onTap: () => provider.selectNode(frame.id),
        );
      }).toList(),
    );
  }
}
