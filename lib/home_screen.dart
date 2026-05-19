import 'dart:async';
import 'package:flutter/material.dart';

enum AppState { home, exploring, info, cart }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppState _currentState = AppState.home;
  
  Offset _petPosition = Offset.zero;
  bool _isDraggingPet = false;
  bool _isFalling = false;
  bool _hasInitializedPetPos = false;

  // Walking system
  Timer? _inactivityTimer;
  Timer? _walkingTimer;
  bool _isWalking = false;
  int _walkDirection = 1; // 1 for right, -1 for left
  int _cartQuantity = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasInitializedPetPos) {
      final size = MediaQuery.of(context).size;
      _petPosition = Offset(size.width / 2 - 100, size.height / 2 - 100);
      _hasInitializedPetPos = true;
    }
  }

  @override
  void dispose() {
    _inactivityTimer?.cancel();
    _walkingTimer?.cancel();
    super.dispose();
  }

  void _resetInactivityTimer() {
    _cancelTimers();
    if (_currentState == AppState.home || _isDraggingPet || _isFalling) return;

    _inactivityTimer = Timer(const Duration(seconds: 3), () {
      _startWalking();
    });
  }

  void _cancelTimers() {
    _inactivityTimer?.cancel();
    _walkingTimer?.cancel();
    setState(() {
      _isWalking = false;
    });
  }

  void _startWalking() {
    if (!mounted || _currentState == AppState.home || _isDraggingPet || _isFalling) return;

    setState(() {
      _isWalking = true;
    });

    _walkingTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted || !_isWalking || _isDraggingPet || _isFalling) {
        timer.cancel();
        return;
      }

      final size = MediaQuery.of(context).size;
      final double phoneLeft = size.width * 0.15;
      final double phoneRight = size.width * 0.85;

      final double phoneTop = size.height * 0.15;
      final double TELEFONO_Y = phoneTop - 120;
      
      final petWidthVisible = 200 * 0.4; // pet scale
      
      double leftBound;
      double rightBound;

      // In cart, ignore phone surface
      if (_currentState == AppState.cart || (_petPosition.dy - TELEFONO_Y).abs() >= 20) {
        // Floor bounds
        leftBound = petWidthVisible / 2;
        rightBound = size.width - petWidthVisible / 2;
      } else {
        // On phone bounds
        leftBound = phoneLeft + petWidthVisible / 2;
        rightBound = phoneRight - petWidthVisible / 2;
      }

      setState(() {
        double newX = _petPosition.dx + (_walkDirection * 3.0);
        _petPosition = Offset(newX, _petPosition.dy);
        
        final newCenterX = newX + 100;
        if (newCenterX <= leftBound) {
          _walkDirection = 1;
        } else if (newCenterX >= rightBound) {
          _walkDirection = -1;
        }
      });
    });
  }

  void _resetToHome() {
    _cancelTimers();
    setState(() {
      if (_currentState == AppState.cart) {
        // Go back to exploring phone
        _currentState = AppState.exploring;
        _resetInactivityTimer();
        return;
      }

      _currentState = AppState.home;
      _isDraggingPet = false;
      _isFalling = false;
      final size = MediaQuery.of(context).size;
      _petPosition = Offset(size.width / 2 - 100, size.height / 2 - 100);
    });
  }

  void _startExploring() {
    setState(() {
      _currentState = AppState.exploring;
      final size = MediaQuery.of(context).size;
      _isFalling = true;
      _petPosition = Offset(size.width / 2 - 100, size.height - 180);
    });
    
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted && _currentState == AppState.exploring) {
        setState(() {
          _isFalling = false;
        });
        _resetInactivityTimer();
      }
    });
  }

  void _goToCart() {
    setState(() {
      _currentState = AppState.cart;
      // Force pet to fall to the floor if it was on the phone
      _isFalling = true;
      final size = MediaQuery.of(context).size;
      _petPosition = Offset(_petPosition.dx, size.height - 180);
    });
    
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted && _currentState == AppState.cart) {
        setState(() {
          _isFalling = false;
        });
        _resetInactivityTimer();
      }
    });
  }

  void _onPetPanStart(DragStartDetails details) {
    if (_currentState == AppState.home) return;
    _cancelTimers();
    setState(() {
      _isDraggingPet = true;
      _isFalling = false;
      if (_currentState == AppState.info) {
        _currentState = AppState.exploring;
      }
    });
  }

  void _onPetPanUpdate(DragUpdateDetails details) {
    if (_currentState == AppState.home) return;
    setState(() {
      _petPosition += details.delta;
    });
  }

  void _onPetPanEnd(DragEndDetails details) {
    if (_currentState == AppState.home) return;
    
    final size = MediaQuery.of(context).size;
    setState(() {
      _isDraggingPet = false;
      _isFalling = true;
    });

    final double phoneLeft = size.width * 0.15;
    final double phoneRight = size.width * 0.85;
    final double phoneTop = size.height * 0.15;
    final double phoneBottom = size.height * 0.85;

    final double petCenterX = _petPosition.dx + 100;
    final double petCenterY = _petPosition.dy + 100;

    final bool isOverPhone = petCenterX > phoneLeft &&
        petCenterX < phoneRight &&
        petCenterY > phoneTop &&
        petCenterY < phoneBottom;

    final double SUELO_Y = size.height - 180;
    final double TELEFONO_Y = phoneTop - 120; 

    double targetY;
    // In Cart, the phone isn't a surface
    if (isOverPhone && _currentState != AppState.cart) {
      targetY = TELEFONO_Y;
    } else {
      targetY = SUELO_Y;
    }

    setState(() {
      _petPosition = Offset(_petPosition.dx, targetY);
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      if (!mounted || _isDraggingPet) return;
      setState(() {
        _isFalling = false;
        if (targetY == TELEFONO_Y && _currentState == AppState.exploring) {
          _currentState = AppState.info;
        }
      });
      _resetInactivityTimer();
    });
  }

  String _getPetAsset() {
    if (_isDraggingPet || _isFalling) {
      return 'assets/gifs/HANGINGPET3.gif';
    } else if (_isWalking) {
      return 'assets/gifs/WALKINGPET.gif';
    } else {
      return 'assets/gifs/IDLEPET.gif';
    }
  }

  Duration get _petAnimationDuration {
    if (_isDraggingPet) return Duration.zero;
    if (_isWalking) return const Duration(milliseconds: 50);
    return const Duration(milliseconds: 600);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isHome = _currentState == AppState.home;
    final showInfo = _currentState == AppState.info;
    final isExploringOrInfo = _currentState == AppState.exploring || _currentState == AppState.info;
    final isCart = _currentState == AppState.cart;

    String topTitle = 'NOTHING (R)';
    if (isCart) topTitle = 'CARRITO (1)';
    else if (!isHome) topTitle = 'phone (3)';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // 1. Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.5, 0.8, 1.0],
                colors: [
                  Colors.black,
                  Color(0xFF0D2531),
                  Color(0xFFE5F0F5),
                  Colors.black,
                ],
              ),
            ),
          ),
          
          // 2. Subtle Dot Pattern
          Positioned.fill(
            child: CustomPaint(
              painter: _DotPatternPainter(),
            ),
          ),

          // 3. Phone (Middle Layer)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            top: isExploringOrInfo ? size.height * 0.15 : size.height * 0.3,
            left: 0,
            right: 0,
            bottom: isExploringOrInfo ? size.height * 0.05 : -size.height * 0.5,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 800),
              opacity: isExploringOrInfo ? 1.0 : 0.0,
              child: IgnorePointer(
                ignoring: !isExploringOrInfo,
                child: GestureDetector(
                  onTap: () {
                    if (_currentState == AppState.exploring) {
                      setState(() => _currentState = AppState.info);
                    }
                  },
                  child: Image.asset(
                    'assets/images/phone_nothing.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),

          // 4. Info Dialog (Top Layer)
          Positioned(
            top: size.height * 0.18,
            left: size.width * 0.1,
            right: size.width * 0.1,
            child: AnimatedScale(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutBack,
              scale: showInfo ? 1.0 : 0.8,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: showInfo ? 1.0 : 0.0,
                child: IgnorePointer(
                  ignoring: !showInfo,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 15,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Text(
                      "At the heart of Glyph Interface, the Glyph Matrix displays notifications and much more. From important alerts to functions and games, it's more than light. It's where a new experience begins.",
                      style: TextStyle(
                        fontFamily: 'Serif',
                        fontSize: 16,
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.justify,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 4.5. Cart View (Top Layer)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            top: isCart ? size.height * 0.15 : size.height * 0.2,
            left: size.width * 0.08,
            right: size.width * 0.08,
            bottom: isCart ? size.height * 0.18 : size.height * 0.15,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 400),
              opacity: isCart ? 1.0 : 0.0,
              child: IgnorePointer(
                ignoring: !isCart,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade600.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Mini phone image
                          Image.asset(
                            'assets/images/phone_nothing.png',
                            height: 100,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Phone (3), White, 12+256GB",
                                  style: TextStyle(
                                    fontFamily: 'Serif',
                                    fontSize: 16,
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  "MX\$ 16,499",
                                  style: TextStyle(
                                    fontFamily: 'Serif',
                                    fontSize: 16,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                // Quantity selector
                                Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          if (_cartQuantity > 1) setState(() => _cartQuantity--);
                                        },
                                        child: const Text("-", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(width: 16),
                                      Text("$_cartQuantity", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                      const SizedBox(width: 16),
                                      GestureDetector(
                                        onTap: () => setState(() => _cartQuantity++),
                                        child: const Text("+", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          )
                        ],
                      ),
                      const Spacer(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Total:",
                            style: TextStyle(fontFamily: 'Serif', fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            "MX\$ ${16499 * _cartQuantity}",
                            style: const TextStyle(fontFamily: 'Serif', fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Impuestos incluidos. Cargo de envío calculado en checkout.",
                        style: TextStyle(fontFamily: 'Serif', fontSize: 10, color: Colors.white.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 5. UI elements (Top & Bottom)
          SafeArea(
            child: Stack(
              children: [
                // Back Button
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 400),
                  opacity: isHome ? 0.0 : 1.0,
                  child: IgnorePointer(
                    ignoring: isHome,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                        onPressed: _resetToHome,
                        tooltip: 'Atrás',
                      ),
                    ),
                  ),
                ),

                // Cart Icon
                Positioned(
                  right: 0,
                  top: 0,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 400),
                    opacity: isExploringOrInfo ? 1.0 : 0.0,
                    child: IgnorePointer(
                      ignoring: !isExploringOrInfo,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: IconButton(
                          icon: const Icon(Icons.shopping_cart_outlined, color: Colors.white, size: 28),
                          onPressed: _goToCart,
                          tooltip: 'Carrito',
                        ),
                      ),
                    ),
                  ),
                ),

                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top Text
                    Padding(
                      padding: const EdgeInsets.only(top: 40.0),
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 600),
                          transitionBuilder: (Widget child, Animation<double> animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: ScaleTransition(
                                scale: animation,
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            topTitle,
                            key: ValueKey<String>(topTitle),
                            style: const TextStyle(
                              fontFamily: 'NDot',
                              color: Colors.white,
                              fontSize: 48,
                              letterSpacing: 2.0,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Bottom Button (Home or Checkout)
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 400),
                      opacity: isHome || isCart ? 1.0 : 0.0,
                      child: IgnorePointer(
                        ignoring: !isHome && !isCart,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 50.0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.grey.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: isHome ? _startExploring : () {/* Checkout Action */},
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 40.0,
                                    vertical: 16.0,
                                  ),
                                  child: Text(
                                    isHome ? 'DESCUBRE' : 'CHECKOUT',
                                    style: const TextStyle(
                                      fontFamily: 'Serif',
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 6. Pet (Absolute Top Layer)
          AnimatedPositioned(
            duration: _petAnimationDuration,
            curve: _isFalling ? Curves.easeInQuad : Curves.linear,
            left: _petPosition.dx,
            top: _petPosition.dy,
            child: GestureDetector(
              onPanStart: _onPanStartPetWrap,
              onPanUpdate: _onPetPanUpdate,
              onPanEnd: _onPetPanEnd,
              onPanCancel: () {
                if (_isDraggingPet) {
                  _onPetPanEnd(DragEndDetails(primaryVelocity: 0));
                }
              },
              child: AnimatedScale(
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeInOutBack,
                scale: isHome ? 1.0 : 0.4,
                child: Transform.scale(
                  scaleX: _isWalking ? _walkDirection.toDouble() : 1.0,
                  alignment: Alignment.center,
                  child: Image.asset(
                    _getPetAsset(),
                    height: 200,
                    width: 200,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onPanStartPetWrap(DragStartDetails details) {
    _onPetPanStart(details);
  }
}

class _DotPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..style = PaintingStyle.fill;

    const double spacing = 40.0;
    const double radius = 1.5;

    for (double x = spacing / 2; x < size.width; x += spacing) {
      for (double y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
