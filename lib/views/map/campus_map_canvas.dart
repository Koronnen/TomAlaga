import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/map_pin_model.dart';

class CampusMapCanvas extends StatefulWidget {
  final String mapPath;
  final List<MapPinModel> pins;
  final MapPinModel? draftPin;
  final PinPlacementMode placementMode;
  final ValueChanged<PinPlacementMode>? onPlacementModeChanged;
  final void Function(double normX, double normY)? onDraftChanged;
  final void Function(double normX, double normY)? onConfirmedLocation;
  final ValueChanged<MapPinModel>? onPinTap;
  final List<CampusLandmark> landmarks;
  final bool showModeToggle;
  final bool showPlacementOverlay;
  final String confirmButtonLabel;

  /// When true (default) the map can be panned/zoomed and used for pin
  /// placement. When false it renders as a stationary, framed 1:1 card
  /// (no InteractiveViewer) where pins are still tappable via [onPinTap].
  final bool interactive;

  const CampusMapCanvas({
    super.key,
    this.mapPath = 'assets/maps/ust_campus_map.png',
    this.pins = const [],
    this.draftPin,
    this.placementMode = PinPlacementMode.none,
    this.onPlacementModeChanged,
    this.onDraftChanged,
    this.onConfirmedLocation,
    this.onPinTap,
    this.landmarks = const [],
    this.showModeToggle = true,
    this.showPlacementOverlay = true,
    this.confirmButtonLabel = 'Confirm Pin Location',
    this.interactive = true,
  });

  @override
  State<CampusMapCanvas> createState() => _CampusMapCanvasState();
}

class _CampusMapCanvasState extends State<CampusMapCanvas> {
  static const Color _yellow = Color(0xFFFEC00F);
  static const Color _black = Color(0xFF111111);

  final TransformationController _transformController =
      TransformationController();

  double _viewportWidth = 1;
  double _viewportHeight = 1;
  double _mapSize = 1;
  double _centerNormX = 0.5;
  double _centerNormY = 0.5;

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_recomputeCenterCoordinate);
  }

  @override
  void dispose() {
    _transformController.removeListener(_recomputeCenterCoordinate);
    _transformController.dispose();
    super.dispose();
  }

  void _recomputeCenterCoordinate() {
    if (widget.placementMode != PinPlacementMode.centerPin) return;
    if (_mapSize <= 1 || _viewportHeight <= 1 || _viewportWidth <= 1) return;

    final inverse = Matrix4.inverted(_transformController.value);
    final viewportCenter = Offset(_viewportWidth / 2, _viewportHeight / 2);
    final mapPoint = MatrixUtils.transformPoint(inverse, viewportCenter);

    final nx = (mapPoint.dx / _mapSize).clamp(0.0, 1.0);
    final ny = (mapPoint.dy / _mapSize).clamp(0.0, 1.0);

    if ((nx - _centerNormX).abs() > 0.0005 ||
        (ny - _centerNormY).abs() > 0.0005) {
      setState(() {
        _centerNormX = nx;
        _centerNormY = ny;
      });
    }
  }

  void _handleConfirm() {
    if (widget.placementMode == PinPlacementMode.centerPin) {
      widget.onConfirmedLocation?.call(_centerNormX, _centerNormY);
    } else if (widget.placementMode == PinPlacementMode.tapToPin &&
        widget.draftPin != null) {
      widget.onConfirmedLocation
          ?.call(widget.draftPin!.mapX, widget.draftPin!.mapY);
    }
  }

  static const double _catMarkerSize = 40;
  static const double _bowlMarkerSize = 32;

  /// Minimum gap between a marker and the map edge, so markers near the
  /// perimeter (e.g. Gate 7) are never sliced by the map's clip.
  static const double _edgeInset = 4;

  /// Clamps a marker's top-left coordinate so the whole marker stays inside
  /// the 1:1 map bounds.
  double _clampToMap(double value, double itemSize) {
    final min = _edgeInset;
    final max = _mapSize - itemSize - _edgeInset;
    if (max < min) return (_mapSize - itemSize) / 2;
    return value.clamp(min, max).toDouble();
  }

  Widget _buildPinMarker(MapPinModel pin) {
    final x = pin.mapX * _mapSize;
    final y = pin.mapY * _mapSize;

    if (pin.type == PinType.bowl) {
      return Positioned(
        left: _clampToMap(x - _bowlMarkerSize / 2, _bowlMarkerSize),
        top: _clampToMap(y - _bowlMarkerSize, _bowlMarkerSize),
        child: GestureDetector(
          onTap: () => widget.onPinTap?.call(pin),
          child: Icon(
            Icons.rice_bowl,
            color: Colors.blue.shade700,
            size: _bowlMarkerSize,
          ),
        ),
      );
    }

    return Positioned(
      left: _clampToMap(x - _catMarkerSize / 2, _catMarkerSize),
      top: _clampToMap(y - _catMarkerSize / 2, _catMarkerSize),
      child: GestureDetector(
        onTap: () => widget.onPinTap?.call(pin),
        child: _CatPhotoMarker(pin: pin, size: _catMarkerSize),
      ),
    );
  }

  /// Map image + pins (+ draft pin in tap-to-pin mode). Shared by the
  /// interactive and stationary layouts.
  Widget _buildMapSurface() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: widget.placementMode == PinPlacementMode.tapToPin
          ? (details) {
              final nx = (details.localPosition.dx / _mapSize).clamp(0.0, 1.0);
              final ny = (details.localPosition.dy / _mapSize).clamp(0.0, 1.0);
              widget.onDraftChanged?.call(nx, ny);
            }
          : null,
      child: Stack(
        children: [
          RepaintBoundary(
            child: Image.asset(
              widget.mapPath,
              width: _mapSize,
              height: _mapSize,
              fit: BoxFit.fill,
            ),
          ),
          ...widget.pins.map(_buildPinMarker),
          if (widget.placementMode == PinPlacementMode.tapToPin &&
              widget.draftPin != null)
            Positioned(
              left: widget.draftPin!.mapX * _mapSize - 18,
              top: widget.draftPin!.mapY * _mapSize - 36,
              child: const Icon(
                Icons.location_on,
                color: Colors.red,
                size: 36,
              ),
            ),
        ],
      ),
    );
  }

  /// Stationary framed map card: 1:1, rounded corners, 1px black border.
  Widget _buildStationaryMap() {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _black, width: 1),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.biggest.shortestSide;
            _mapSize = side > 0 ? side : 1;
            _viewportWidth = _mapSize;
            _viewportHeight = _mapSize;
            return SizedBox(
              width: _mapSize,
              height: _mapSize,
              child: _buildMapSurface(),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.interactive) return _buildStationaryMap();

    final isPlacing = widget.placementMode != PinPlacementMode.none;
    final currentX = widget.placementMode == PinPlacementMode.centerPin
        ? _centerNormX
        : (widget.draftPin?.mapX ?? 0.5);
    final currentY = widget.placementMode == PinPlacementMode.centerPin
        ? _centerNormY
        : (widget.draftPin?.mapY ?? 0.5);

    String activeZoneName = '';
    String? activeLandmark;
    if (isPlacing && widget.showPlacementOverlay) {
      final (_, zoneName) = MapPinModel.detectZone(currentX, currentY);
      activeZoneName = zoneName;
      activeLandmark = MapPinModel.findNearestLandmark(
        currentX,
        currentY,
        widget.landmarks,
      );
    }

    return LayoutBuilder(
      builder: (context, outerConstraints) {
        _viewportHeight = outerConstraints.maxHeight;
        _viewportWidth = outerConstraints.maxWidth;
        final squareSide = _viewportWidth < _viewportHeight
            ? _viewportWidth
            : _viewportHeight;
        _mapSize = squareSide > 0 ? squareSide : 1;

        return Stack(
          children: [
            InteractiveViewer(
              transformationController: _transformController,
              boundaryMargin: EdgeInsets.symmetric(
                horizontal: _viewportWidth / 2,
                vertical: _viewportHeight / 2,
              ),
              minScale: 1.0,
              maxScale: 5.0,
              constrained: false,
              child: SizedBox(
                width: _mapSize,
                height: _mapSize,
                child: _buildMapSurface(),
              ),
            ),
            if (widget.placementMode == PinPlacementMode.centerPin)
              IgnorePointer(
                child: Center(
                  child: Transform.translate(
                    offset: const Offset(0, -18),
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.red,
                      size: 36,
                    ),
                  ),
                ),
              ),
            if (isPlacing && widget.showPlacementOverlay)
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: Color(0xFFDCD6C8), width: 1),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          activeLandmark != null
                              ? 'Near $activeLandmark — $activeZoneName'
                              : activeZoneName,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: _black,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '(${currentX.toStringAsFixed(2)}, ${currentY.toStringAsFixed(2)})',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.black54,
                          ),
                        ),
                        if (widget.showModeToggle &&
                            widget.onPlacementModeChanged != null) ...[
                          const SizedBox(height: 10),
                          SegmentedButton<PinPlacementMode>(
                            style: ButtonStyle(
                              backgroundColor:
                                  WidgetStateProperty.resolveWith((states) {
                                if (states.contains(WidgetState.selected)) {
                                  return _black;
                                }
                                return Colors.white;
                              }),
                              foregroundColor:
                                  WidgetStateProperty.resolveWith((states) {
                                if (states.contains(WidgetState.selected)) {
                                  return _yellow;
                                }
                                return _black;
                              }),
                              side: const WidgetStatePropertyAll(
                                BorderSide(color: _black, width: 1),
                              ),
                              textStyle: WidgetStatePropertyAll(
                                GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            segments: const [
                              ButtonSegment(
                                value: PinPlacementMode.centerPin,
                                label: Text('Center Pin'),
                                icon: Icon(Icons.my_location, size: 16),
                              ),
                              ButtonSegment(
                                value: PinPlacementMode.tapToPin,
                                label: Text('Tap Map'),
                                icon: Icon(Icons.touch_app, size: 16),
                              ),
                            ],
                            selected: {widget.placementMode},
                            onSelectionChanged: (set) =>
                                widget.onPlacementModeChanged!(set.first),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            if (isPlacing &&
                widget.showPlacementOverlay &&
                widget.onConfirmedLocation != null)
              Positioned(
                bottom: 14,
                left: 16,
                right: 16,
                child: FilledButton.icon(
                  onPressed:
                      widget.placementMode == PinPlacementMode.tapToPin &&
                              widget.draftPin == null
                          ? null
                          : _handleConfirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: _yellow,
                    foregroundColor: _black,
                    disabledBackgroundColor: Colors.grey.shade300,
                    disabledForegroundColor: Colors.black38,
                    padding: const EdgeInsets.symmetric(
                      vertical: 15,
                      horizontal: 20,
                    ),
                    textStyle: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                  icon: const Icon(Icons.check, size: 18),
                  label: Text(widget.confirmButtonLabel),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Circular cat photo marker with a fallback paw avatar and a small
/// badge when the cat is due for its 7-day check-in.
class _CatPhotoMarker extends StatelessWidget {
  final MapPinModel pin;
  final double size;

  const _CatPhotoMarker({required this.pin, required this.size});

  Widget _fallback() {
    return Container(
      width: size,
      height: size,
      color: Colors.deepOrange.shade100,
      alignment: Alignment.center,
      child: Icon(Icons.pets, color: Colors.deepOrange, size: size * 0.55),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? url = pin.imageUrl;
    final hasUrl = url != null && url.isNotEmpty;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(
                color: pin.needsHealthCheck ? Colors.deepOrange : Colors.white,
                width: 2.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black38,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(
              child: hasUrl
                  ? Image.network(
                      url,
                      fit: BoxFit.cover,
                      width: size,
                      height: size,
                      cacheWidth: 120,
                      errorBuilder: (_, __, ___) => _fallback(),
                      loadingBuilder: (context, child, progress) =>
                          progress == null ? child : _fallback(),
                    )
                  : _fallback(),
            ),
          ),
          if (pin.needsHealthCheck)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: Colors.deepOrange,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(
                  Icons.priority_high,
                  size: 11,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}