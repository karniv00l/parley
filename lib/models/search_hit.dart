import 'file_info.dart';
import 'post.dart';

enum SearchTab { messages, files, channels, people }

class SearchHit {
  const SearchHit({required this.post, this.channelDisplay = ''});

  final MmPost post;
  final String channelDisplay;
}

class SearchResults {
  const SearchResults({
    this.messages = const [],
    this.filePosts = const [],
    this.files = const [],
  });

  final List<SearchHit> messages;
  final List<SearchHit> filePosts;
  final List<MmFileInfo> files;
}
