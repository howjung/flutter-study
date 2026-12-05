/// A stone color, which also identifies a player.
enum Stone {
  black,
  white;

  /// The opponent's color.
  Stone get opponent => this == black ? white : black;
}

/// The number of lines on each side of the board.
const boardSize = 15;

const _directions = [(0, 1), (1, 0), (1, 1), (1, -1)];

/// Rules of two-player Gomoku: five or more in a row wins, black moves first.
class Gomoku {
  final _board = [
    for (var i = 0; i < boardSize; i++) List<Stone?>.filled(boardSize, null),
  ];
  var _moveCount = 0;
  var _turn = Stone.black;
  Stone? _winner;

  /// The player who moves next.
  Stone get turn => _turn;

  /// The player who made five in a row, or `null` if nobody has yet.
  Stone? get winner => _winner;

  /// Whether the board is full and nobody won.
  bool get isDraw => _winner == null && _moveCount == boardSize * boardSize;

  /// Returns the stone at ([row], [column]), or `null` if it is empty.
  Stone? stoneAt(int row, int column) => _board[row][column];

  /// Places the current player's stone and returns whether the move was legal.
  ///
  /// A move is illegal when the game is over or the point is taken.
  bool place(int row, int column) {
    if (_winner != null || _board[row][column] != null) {
      return false;
    }
    _board[row][column] = _turn;
    _moveCount++;
    if (_makesFive(row, column)) {
      _winner = _turn;
    } else {
      _turn = _turn.opponent;
    }
    return true;
  }

  bool _makesFive(int row, int column) {
    for (final (rowStep, columnStep) in _directions) {
      final length =
          1 +
          _countFrom(row, column, rowStep, columnStep) +
          _countFrom(row, column, -rowStep, -columnStep);
      if (length >= 5) {
        return true;
      }
    }
    return false;
  }

  /// Counts same-colored stones next to the start point along one direction.
  int _countFrom(int row, int column, int rowStep, int columnStep) {
    final color = _board[row][column];
    var count = 0;
    var r = row + rowStep;
    var c = column + columnStep;
    while (r >= 0 &&
        r < boardSize &&
        c >= 0 &&
        c < boardSize &&
        _board[r][c] == color) {
      count++;
      r += rowStep;
      c += columnStep;
    }
    return count;
  }
}
