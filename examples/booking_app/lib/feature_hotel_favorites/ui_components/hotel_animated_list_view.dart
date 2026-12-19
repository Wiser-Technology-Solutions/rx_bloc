import 'package:animated_stream_list/animated_stream_list.dart';
import 'package:favorites_advanced_base/models.dart';
import 'package:favorites_advanced_base/ui_components.dart';
import 'package:flutter_rx_bloc/flutter_rx_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../base/common_blocs/hotel_manage_bloc.dart';

class HotelAnimatedListView extends StatelessWidget {
  const HotelAnimatedListView({
    required Stream<List<Hotel>> hotelList,
    List<Hotel>? initialList,
    Function(Hotel)? onHotelPressed,
    super.key,
  })  : _hotelList = hotelList,
        _initialList = initialList,
        _onHotelPressed = onHotelPressed;

  final Function(Hotel)? _onHotelPressed;
  final Stream<List<Hotel>> _hotelList;
  final List<Hotel>? _initialList;

  @override
  Widget build(BuildContext context) => AnimatedStreamList<Hotel>(
        streamList: _hotelList,
        primary: true,
        initialList: _initialList,
        padding: const EdgeInsets.only(bottom: 67),
        itemBuilder: (item, index, context, animation) => _createTile(
          HotelListItem(
            hotel: item,
            onCardPressed: (item) => _onHotelPressed?.call(item),
            onFavorite: (hotel, isFavorite) =>
                RxBlocProvider.of<HotelManageBlocType>(context)
                    .events
                    .markAsFavorite(hotel: hotel, isFavorite: isFavorite),
          ),
          animation,
        ),
        itemRemovedBuilder: (item, index, context, animation) =>
            _createRemovedTile(
          HotelListItem(
            hotel: item,
            onFavorite: (_, isFavorite) {},
            onCardPressed: (hotel) {},
          ),
          animation,
        ),
      );

  Widget _createTile(HotelListItem item, Animation<double> animation) =>
      SizeTransition(
        axis: Axis.vertical,
        sizeFactor: animation,
        child: item,
      );

  Widget _createRemovedTile(HotelListItem item, Animation<double> animation) =>
      SizeTransition(
        axis: Axis.vertical,
        sizeFactor: animation,
        child: item,
      );
}
