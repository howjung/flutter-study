import 'dart:math';

/// 게임 월드 크기(논리 좌표). 화면에는 비율을 유지한 채 확대·축소해서 그린다.
const worldWidth = 400.0;
const worldHeight = 600.0;

const birdX = 100.0;
const birdRadius = 15.0;
const gravity = 1400.0;
const flapVelocity = -420.0;

const pipeWidth = 60.0;
const pipeGap = 160.0;
const pipeSpacing = 220.0;
const pipeSpeed = 150.0;

enum GameStatus { ready, playing, over }

class Pipe {
  Pipe(this.x, this.gapTop);

  double x;
  final double gapTop;
  bool passed = false;
}

class FlappyGame {
  FlappyGame({Random? random}) : _random = random ?? Random();

  final Random _random;

  GameStatus status = GameStatus.ready;
  double birdY = worldHeight / 2;
  double velocity = 0;
  int score = 0;
  int best = 0;
  final List<Pipe> pipes = [];

  void tap() {
    if (status == GameStatus.over) {
      _reset();
      return;
    }
    status = GameStatus.playing;
    velocity = flapVelocity;
  }

  /// [dt]초만큼 게임을 진행한다.
  void update(double dt) {
    if (status != GameStatus.playing) return;

    velocity += gravity * dt;
    birdY += velocity * dt;
    if (birdY < birdRadius) {
      birdY = birdRadius;
      velocity = 0;
    }

    for (final pipe in pipes) {
      pipe.x -= pipeSpeed * dt;
      if (!pipe.passed && pipe.x + pipeWidth < birdX) {
        pipe.passed = true;
        score++;
        best = max(best, score);
      }
    }
    pipes.removeWhere((pipe) => pipe.x + pipeWidth < 0);
    if (pipes.isEmpty || pipes.last.x <= worldWidth - pipeSpacing) {
      // 틈이 화면 위아래 끝에 붙지 않도록 50px 여백을 둔다.
      final gapTop = 50 + _random.nextDouble() * (worldHeight - pipeGap - 100);
      pipes.add(Pipe(worldWidth, gapTop));
    }

    if (birdY + birdRadius >= worldHeight || pipes.any(_hits)) {
      status = GameStatus.over;
    }
  }

  bool _hits(Pipe pipe) {
    // 원(새)에서 파이프에 가장 가까운 x를 구해 위아래 파이프와 거리를 비교한다.
    final dx = birdX - birdX.clamp(pipe.x, pipe.x + pipeWidth);
    final topDy = max(0.0, birdY - pipe.gapTop);
    final bottomDy = max(0.0, pipe.gapTop + pipeGap - birdY);
    const r2 = birdRadius * birdRadius;
    return dx * dx + topDy * topDy < r2 || dx * dx + bottomDy * bottomDy < r2;
  }

  void _reset() {
    status = GameStatus.ready;
    birdY = worldHeight / 2;
    velocity = 0;
    score = 0;
    pipes.clear();
  }
}
