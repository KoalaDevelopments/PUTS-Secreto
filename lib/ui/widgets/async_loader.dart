import 'package:material_ui/material_ui.dart';

import '../../data/secreto_repository.dart';
import '../secreto_scope.dart';
import 'kit.dart';

/// Loads [load] from the repository and builds [builder] with the result, with
/// the loading and error states and pull to refresh.
class AsyncLoader<T> extends StatefulWidget {
  const AsyncLoader({
    super.key,
    required this.load,
    required this.builder,
    this.loadingLabel = 'Carregando',
  });

  final Future<T> Function(SecretoRepository repository) load;

  /// The content. Call `reload` after a change to load it again.
  final Widget Function(
    BuildContext context,
    T data,
    Future<void> Function() reload,
  )
  builder;

  final String loadingLabel;

  @override
  State<AsyncLoader<T>> createState() => _AsyncLoaderState<T>();
}

class _AsyncLoaderState<T> extends State<AsyncLoader<T>> {
  late Future<T> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = widget.load(SecretoScope.repositoryOf(context));
  }

  Future<void> _reload() async {
    final future = widget.load(SecretoScope.repositoryOf(context));
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // shown by the builder
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return LoadingView(label: widget.loadingLabel);
      }
      if (snapshot.hasError) {
        final error = snapshot.error;
        return Center(
          child: MessageView(
            title: 'Não deu pra carregar',
            body: error is SecretoException
                ? error.message
                : 'Confere a internet e tenta de novo.',
            action: 'Tentar de novo',
            onAction: _reload,
            danger: true,
          ),
        );
      }
      return RefreshIndicator(
        onRefresh: _reload,
        child: widget.builder(context, snapshot.data as T, _reload),
      );
    },
  );
}
