import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Reusable multi-tone 2x2 grid menu icon matching `assets/icons/menu_grid.svg`.
class MenuGridIcon extends StatelessWidget {
  const MenuGridIcon({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _MenuGridSvgPainter()),
    );
  }
}

/// Reusable All Items icon matching `assets/icons/all_items.svg`.
class AllItemsSvgIcon extends StatelessWidget {
  const AllItemsSvgIcon({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _AllItemsSvgPainter()),
    );
  }
}

/// Default Login item-type icon matching `assets/icons/item_type_login.svg`.
class LoginItemTypeSvgIcon extends StatelessWidget {
  const LoginItemTypeSvgIcon({super.key, this.size = 24});

  final double size;

  static const String _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">'
      '<g transform="translate(24.66, 0)">'
      '<g>'
      '<path fill="#C3DFD0" d="M372.08,141.725v235.935c0,62.369-40.211,115.465-95.933,134.339h-89.614c-55.722-18.875-95.933-71.97-95.933-134.339v-70.575c8.124,2.298,16.905,3.529,26.014,3.529c10.258,0,20.024-1.559,29.051-4.432v71.478c0,47.761,38.406,86.578,85.675,86.578s85.675-38.816,85.675-86.578V141.725c0-2.216-0.082-4.431-0.246-6.647c-0.082-0.657-0.082-1.395-0.164-2.052c-0.082-0.657-0.164-1.231-0.246-1.805v-0.492c-0.082-0.492-0.164-0.985-0.246-1.478c0-0.246-0.082-0.492-0.082-0.738c-0.082-0.41-0.164-0.903-0.246-1.313c0-0.246-0.082-0.492-0.082-0.738c0-0.082,0-0.164-0.082-0.164c-0.082-0.492-0.164-0.985-0.246-1.477c-0.164-0.657-0.246-1.395-0.41-2.052c-0.164-0.492-0.246-1.067-0.411-1.641c-0.082-0.328-0.164-0.656-0.246-0.985c-0.164-0.738-0.328-1.395-0.574-2.134c0-0.164-0.082-0.328-0.164-0.492c0-0.164-0.082-0.328-0.082-0.492c-0.082-0.328-0.164-0.575-0.329-0.903c-0.082-0.41-0.164-0.82-0.328-1.231c-0.164-0.492-0.329-0.985-0.492-1.477c-0.082-0.246-0.164-0.492-0.246-0.738c-0.164-0.492-0.41-0.985-0.574-1.396c-0.082-0.41-0.246-0.903-0.41-1.313c-0.082-0.082-0.082-0.082-0.082-0.164c-0.164-0.246-0.246-0.492-0.328-0.82c-0.164-0.328-0.247-0.657-0.41-0.985c-0.164-0.246-0.246-0.575-0.41-0.903c-0.164-0.329-0.329-0.657-0.411-0.985c-0.082-0.082-0.082-0.164-0.082-0.164c-0.164-0.246-0.246-0.574-0.411-0.821c-0.164-0.328-0.328-0.738-0.492-1.066c-0.164-0.329-0.246-0.575-0.41-0.821c-0.082-0.328-0.246-0.575-0.41-0.903c-0.164-0.246-0.246-0.492-0.41-0.739c0-0.082-0.082-0.164-0.082-0.164c-0.246-0.411-0.41-0.821-0.657-1.231c-0.246-0.492-0.575-0.985-0.82-1.477c-0.082-0.246-0.247-0.41-0.329-0.575c-0.246-0.492-0.492-0.903-0.738-1.313c-0.082,0-0.082-0.082-0.082-0.082c-0.328-0.575-0.657-1.149-1.067-1.724c-0.164-0.246-0.328-0.575-0.492-0.82c-0.246-0.329-0.41-0.574-0.574-0.821v-0.082c-0.41-0.493-0.738-0.985-1.067-1.478c-0.082-0.082-0.082-0.164-0.164-0.246c-0.164-0.246-0.411-0.575-0.574-0.821c-0.246-0.246-0.411-0.574-0.657-0.82c0-0.082-0.082-0.164-0.082-0.246c-0.328-0.328-0.574-0.657-0.82-0.985c0-0.082-0.082-0.082-0.082-0.164c-0.082,0-0.082-0.082-0.164-0.164c0,0,0-0.082-0.082-0.082c-0.328-0.492-0.656-0.903-0.985-1.313l-1.231-1.477c-0.411-0.41-0.739-0.821-1.067-1.231c-0.164-0.164-0.329-0.41-0.492-0.574c-0.082-0.082-0.164-0.164-0.164-0.164c-0.328-0.329-0.657-0.657-0.903-0.985c-0.492-0.492-0.903-0.985-1.395-1.477c-0.493-0.492-0.903-0.903-1.396-1.395l-1.395-1.395c-0.492-0.41-0.903-0.821-1.395-1.231c0,0,0-0.082-0.082-0.082c0,0,0,0-0.082-0.082c-0.41-0.411-0.902-0.821-1.395-1.231c-0.082,0-0.082-0.082-0.164-0.082c-0.41-0.41-0.903-0.82-1.313-1.149c-0.492-0.41-1.067-0.821-1.559-1.231c-0.328-0.329-0.739-0.575-1.149-0.903c-0.082-0.082-0.246-0.164-0.41-0.328c-0.329-0.246-0.739-0.492-1.067-0.738c-0.082-0.082-0.082-0.082-0.164-0.164c-0.164-0.082-0.246-0.164-0.328-0.246c-0.082,0-0.164-0.082-0.247-0.082c-0.328-0.329-0.738-0.575-1.149-0.821c-0.082-0.082-0.164-0.164-0.246-0.246c-0.574-0.329-1.149-0.739-1.641-1.067c-0.574-0.328-1.067-0.657-1.559-0.985c-0.082,0-0.082,0-0.164-0.082c-1.066-0.657-2.215-1.313-3.282-1.888c-0.657-0.328-1.231-0.656-1.887-0.985c-0.575-0.328-1.149-0.656-1.724-0.903c-0.082-0.082-0.164-0.082-0.246-0.082c-0.492-0.328-0.985-0.492-1.477-0.738c-0.41-0.247-0.903-0.41-1.313-0.575c0,0,0,0,0-0.082c-0.329-0.082-0.657-0.246-0.985-0.328c-0.492-0.246-1.067-0.492-1.641-0.739c-0.082-0.082-0.164-0.082-0.246-0.082c-0.492-0.246-0.903-0.41-1.395-0.575h-0.082c-0.492-0.246-0.985-0.41-1.477-0.574c-0.246-0.082-0.41-0.164-0.575-0.164c-0.164-0.082-0.328-0.164-0.41-0.164c-0.41-0.164-0.82-0.246-1.231-0.41c-0.574-0.164-1.067-0.328-1.641-0.492c-0.164-0.082-0.329-0.164-0.574-0.164c-0.575-0.164-1.067-0.328-1.641-0.492c-0.575-0.164-1.149-0.328-1.723-0.492c-0.164,0-0.328-0.082-0.41-0.082c-0.492-0.082-0.985-0.246-1.477-0.328c-0.246-0.082-0.41-0.082-0.574-0.164c-0.492-0.082-0.985-0.164-1.477-0.328h-0.246c-0.164,0-0.246-0.082-0.329-0.082c-0.492-0.082-1.067-0.164-1.559-0.246c-0.082-0.082-0.164-0.082-0.246-0.082c-0.575-0.082-1.231-0.164-1.888-0.329h-0.082c-0.657-0.082-1.313-0.164-1.97-0.246h-0.082c-0.492-0.082-1.067-0.164-1.559-0.164c-0.492-0.082-0.903-0.082-1.313-0.082c-0.246-0.082-0.41-0.082-0.575-0.082c-0.082,0-0.246-0.082-0.328-0.082h-0.903c-0.082-0.082-0.082-0.082-0.164-0.082c-0.41,0-0.821,0-1.313-0.082h-2.052c-0.739-0.082-1.395-0.082-2.134-0.082c-29.872,0-56.132,15.51-71.478,38.981c-1.477,2.216-2.79,4.513-4.021,6.812c-1.313,2.462-2.462,4.924-3.529,7.385c-0.985,2.462-1.888,5.006-2.708,7.632c-0.328,0.903-0.575,1.887-0.821,2.872c-0.246,0.657-0.411,1.395-0.574,2.052c-1.231,4.924-1.969,10.012-2.38,15.182v1.067H90.681v-0.82C93.553,60.646,155.594,0,231.34,0c2.134,0,4.267,0.082,6.401,0.164c1.395,0.082,2.708,0.082,4.021,0.246c3.201,0.246,6.319,0.575,9.438,1.067c1.313,0.082,2.544,0.328,3.857,0.574c1.888,0.329,3.775,0.657,5.663,1.067c1.97,0.411,3.857,0.903,5.745,1.395c2.298,0.575,4.513,1.231,6.811,1.887c1.887,0.657,3.775,1.231,5.663,1.969c3.118,1.067,6.073,2.298,9.027,3.693c1.477,0.575,2.955,1.231,4.35,1.97c2.052,0.985,4.103,2.052,6.073,3.118c1.97,1.067,3.939,2.216,5.908,3.447c1.888,1.149,3.857,2.38,5.663,3.693c1.806,1.231,3.611,2.462,5.417,3.857c0.082,0,0.164,0.082,0.328,0.164c1.723,1.396,3.447,2.708,5.088,4.103c5.252,4.35,10.176,9.027,14.69,14.115c1.477,1.641,2.954,3.364,4.349,5.006c0.082,0.082,0.164,0.246,0.247,0.328c1.395,1.723,2.708,3.447,4.021,5.17c1.313,1.806,2.626,3.611,3.939,5.499c1.231,1.887,2.462,3.857,3.611,5.744c1.067,1.723,2.052,3.447,3.036,5.252c4.35,7.878,7.961,16.249,10.668,25.03c0.575,1.724,1.067,3.447,1.559,5.252c0.492,1.641,0.903,3.283,1.313,5.006c0.164,0.657,0.328,1.395,0.492,2.052c0.328,1.723,0.657,3.365,0.985,5.088c0.328,1.641,0.657,3.283,0.82,4.924c0.329,2.134,0.657,4.267,0.821,6.401c0.164,1.477,0.328,2.955,0.328,4.432c0.164,1.148,0.246,2.298,0.246,3.447C371.998,137.376,372.08,139.51,372.08,141.725z"/>'
      '<path opacity="0.2" fill="#5D5D5D" d="M145.83,136.358c-0.014,0.22-0.028,0.447-0.041,0.675H90.67c0.007-0.268,0.021-0.537,0.034-0.806c1.294-3.869,13.136-6.905,27.545-6.905c14.526,0,26.443,3.084,27.573,7.001C145.823,136.337,145.83,136.344,145.83,136.358z"/>'
      '</g>'
      '<path fill="#EAD66C" d="M462.679,201.632l-0.329,6.976l-13.294,283.778c0,10.832-8.781,19.613-19.695,19.613H33.318c-10.915,0-19.696-8.781-19.696-19.613l-0.164-3.282L4.185,290.098L0,201.632c0-10.832,8.781-19.613,19.614-19.613h423.452C453.898,182.019,462.679,190.8,462.679,201.632z"/>'
      '<path fill="#5B5743" d="M293.481,316.501c0-34.319-27.821-62.141-62.141-62.141s-62.141,27.821-62.141,62.141c0,26.26,16.29,48.716,39.315,57.814c-9.154,27.688-22.094,65.646-22.094,65.646h42.338h5.163h42.338c0,0-12.94-37.958-22.094-65.646C277.191,365.217,293.481,342.762,293.481,316.501z"/>'
      '<path opacity="0.08" fill="#040000" d="M462.679,201.632l-0.329,6.976l-13.294,283.778c0,10.832-8.781,19.613-19.695,19.613H231.34V182.019h85.675v-40.294c0-2.216-0.082-4.431-0.246-6.647c-0.082-0.657-0.082-1.395-0.164-2.052c-0.082-0.657-0.164-1.231-0.246-1.805v-0.492c-0.082-0.492-0.164-0.985-0.246-1.478c0-0.246-0.082-0.492-0.082-0.738c-0.082-0.41-0.164-0.903-0.246-1.313c0-0.246-0.082-0.492-0.082-0.738c0-0.082,0-0.164-0.082-0.164c-0.082-0.492-0.164-0.985-0.246-1.477c-0.164-0.657-0.246-1.395-0.41-2.052c-0.164-0.492-0.246-1.067-0.411-1.641c-0.082-0.328-0.164-0.656-0.246-0.985c-0.164-0.738-0.328-1.395-0.574-2.134c0-0.164-0.082-0.328-0.164-0.492c0-0.164-0.082-0.328-0.082-0.492c-0.082-0.328-0.164-0.575-0.329-0.903c-0.082-0.41-0.164-0.82-0.328-1.231c-0.164-0.492-0.329-0.985-0.492-1.477c-0.082-0.246-0.164-0.492-0.246-0.738c-0.164-0.492-0.41-0.985-0.574-1.396c-0.082-0.41-0.246-0.903-0.41-1.313c-0.082-0.082-0.082-0.082-0.082-0.164c-0.164-0.246-0.246-0.492-0.328-0.82c-0.164-0.328-0.247-0.657-0.41-0.985c-0.164-0.246-0.246-0.575-0.41-0.903c-0.164-0.329-0.329-0.657-0.411-0.985c-0.082-0.082-0.082-0.164-0.082-0.164c-0.164-0.246-0.246-0.574-0.411-0.821c-0.164-0.328-0.328-0.738-0.492-1.066c-0.164-0.329-0.246-0.575-0.41-0.821c-0.082-0.328-0.246-0.575-0.41-0.903c-0.164-0.246-0.246-0.492-0.41-0.739c0-0.082-0.082-0.164-0.082-0.164c-0.246-0.411-0.41-0.821-0.657-1.231c-0.246-0.492-0.575-0.985-0.82-1.477c-0.082-0.246-0.247-0.41-0.329-0.575c-0.246-0.492-0.492-0.903-0.738-1.313c-0.082,0-0.082-0.082-0.082-0.082c-0.328-0.575-0.657-1.149-1.067-1.724c-0.164-0.246-0.328-0.575-0.492-0.82c-0.246-0.329-0.41-0.574-0.574-0.821v-0.082c-0.41-0.493-0.738-0.985-1.067-1.478c-0.082-0.082-0.082-0.164-0.164-0.246c-0.164-0.246-0.411-0.575-0.574-0.821c-0.246-0.246-0.411-0.574-0.657-0.82c0-0.082-0.082-0.164-0.082-0.246c-0.328-0.328-0.574-0.657-0.82-0.985c0-0.082-0.082-0.082-0.082-0.164c-0.082,0-0.082-0.082-0.164-0.164c0,0,0-0.082-0.082-0.082c-0.328-0.492-0.656-0.903-0.985-1.313l-1.231-1.477c-0.411-0.41-0.739-0.821-1.067-1.231c-0.164-0.164-0.329-0.41-0.492-0.574c-0.082-0.082-0.164-0.164-0.164-0.164c-0.328-0.329-0.657-0.657-0.903-0.985c-0.492-0.492-0.903-0.985-1.395-1.477c-0.493-0.492-0.903-0.903-1.396-1.395l-1.395-1.395c-0.492-0.41-0.903-0.821-1.395-1.231c0,0,0-0.082-0.082-0.082c0,0,0,0-0.082-0.082c-0.41-0.411-0.902-0.821-1.395-1.231c-0.082,0-0.082-0.082-0.164-0.082c-0.41-0.41-0.903-0.82-1.313-1.149c-0.492-0.41-1.067-0.821-1.559-1.231c-0.328-0.329-0.739-0.575-1.149-0.903c-0.082-0.082-0.246-0.164-0.41-0.328c-0.329-0.246-0.739-0.492-1.067-0.738c-0.082-0.082-0.082-0.082-0.164-0.164c-0.164-0.082-0.246-0.164-0.328-0.246c-0.082,0-0.164-0.082-0.247-0.082c-0.328-0.329-0.738-0.575-1.149-0.821c-0.082-0.082-0.164-0.164-0.246-0.246c-0.574-0.329-1.149-0.739-1.641-1.067c-0.574-0.328-1.067-0.657-1.559-0.985c-0.082,0-0.082,0-0.164-0.082c-1.066-0.657-2.215-1.313-3.282-1.888c-0.657-0.328-1.231-0.656-1.887-0.985c-0.575-0.328-1.149-0.656-1.724-0.903c-0.082-0.082-0.164-0.082-0.246-0.082c-0.492-0.328-0.985-0.492-1.477-0.738c-0.41-0.247-0.903-0.41-1.313-0.575c0,0,0,0,0-0.082c-0.329-0.082-0.657-0.246-0.985-0.328c-0.492-0.246-1.067-0.492-1.641-0.739c-0.082-0.082-0.164-0.082-0.246-0.082c-0.492-0.246-0.903-0.41-1.395-0.575h-0.082c-0.492-0.246-0.985-0.41-1.477-0.574c-0.246-0.082-0.41-0.164-0.575-0.164c-0.164-0.082-0.328-0.164-0.41-0.164c-0.41-0.164-0.82-0.246-1.231-0.41c-0.574-0.164-1.067-0.328-1.641-0.492c-0.164-0.082-0.329-0.164-0.574-0.164c-0.575-0.164-1.067-0.328-1.641-0.492c-0.575-0.164-1.149-0.328-1.723-0.492c-0.164,0-0.328-0.082-0.41-0.082c-0.492-0.082-0.985-0.246-1.477-0.328c-0.246-0.082-0.41-0.082-0.574-0.164c-0.492-0.082-0.985-0.164-1.477-0.328h-0.246c-0.164,0-0.246-0.082-0.329-0.082c-0.492-0.082-1.067-0.164-1.559-0.246c-0.082-0.082-0.164-0.082-0.246-0.082c-0.575-0.082-1.231-0.164-1.888-0.329h-0.082c-0.657-0.082-1.313-0.164-1.97-0.246h-0.082c-0.492-0.082-1.067-0.164-1.559-0.164c-0.492-0.082-0.903-0.082-1.313-0.082c-0.246-0.082-0.41-0.082-0.575-0.082c-0.082,0-0.246-0.082-0.328-0.082h-0.903c-0.082-0.082-0.082-0.082-0.164-0.082c-0.41,0-0.821,0-1.313-0.082h-2.052c-0.739-0.082-1.395-0.082-2.134-0.082V0c2.134,0,4.267,0.082,6.401,0.164c1.395,0.082,2.708,0.082,4.021,0.246c3.201,0.246,6.319,0.575,9.438,1.067c1.313,0.082,2.544,0.328,3.857,0.574c1.888,0.329,3.775,0.657,5.663,1.067c1.97,0.411,3.857,0.903,5.745,1.395c2.298,0.575,4.513,1.231,6.811,1.887c1.887,0.657,3.775,1.231,5.663,1.969c3.118,1.067,6.073,2.298,9.027,3.693c1.477,0.575,2.955,1.231,4.35,1.97c2.052,0.985,4.103,2.052,6.073,3.118c1.97,1.067,3.939,2.216,5.908,3.447c1.888,1.149,3.857,2.38,5.663,3.693c1.806,1.231,3.611,2.462,5.417,3.857c0.082,0,0.164,0.082,0.328,0.164c1.723,1.396,3.447,2.708,5.088,4.103c5.252,4.35,10.176,9.027,14.69,14.115c1.477,1.641,2.954,3.364,4.349,5.006c0.082,0.082,0.164,0.246,0.247,0.328c1.395,1.723,2.708,3.447,4.021,5.17c1.313,1.806,2.626,3.611,3.939,5.499c1.231,1.887,2.462,3.857,3.611,5.744c1.067,1.723,2.052,3.447,3.036,5.252c4.35,7.878,7.961,16.249,10.668,25.03c0.575,1.724,1.067,3.447,1.559,5.252c0.492,1.641,0.903,3.283,1.313,5.006c0.164,0.657,0.328,1.395,0.492,2.052c0.328,1.723,0.657,3.365,0.985,5.088c0.328,1.641,0.657,3.283,0.82,4.924c0.329,2.134,0.657,4.267,0.821,6.401c0.164,1.477,0.328,2.955,0.328,4.432c0.164,1.148,0.246,2.298,0.246,3.447c0.082,2.216,0.164,4.349,0.164,6.565v40.294h70.986C453.898,182.019,462.679,190.8,462.679,201.632z"/>'
      '</g>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      _svg,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

/// Default Credit Card item-type icon matching
/// `assets/icons/item_type_credit_card.svg`.
class CreditCardItemTypeSvgIcon extends StatelessWidget {
  const CreditCardItemTypeSvgIcon({super.key, this.size = 24});

  final double size;

  static const String _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">'
      '<circle fill="#77B3D4" cx="32" cy="32" r="32"/>'
      '<path opacity="0.2" fill="#231F20" d="M52,45c0,2.2-1.8,4-4,4H16c-2.2,0-4-1.8-4-4V25c0-2.2,1.8-4,4-4h32c2.2,0,4,1.8,4,4V45z"/>'
      '<path fill="#FFFFFF" d="M52,43c0,2.2-1.8,4-4,4H16c-2.2,0-4-1.8-4-4V23c0-2.2,1.8-4,4-4h32c2.2,0,4,1.8,4,4V43z"/>'
      '<rect x="12" y="25" fill="#4F5D73" width="40" height="6"/>'
      '<circle fill="#E0995E" cx="38" cy="41" r="2"/>'
      '<circle fill="#E0995E" cx="46" cy="41" r="2"/>'
      '<circle fill="#E0995E" cx="30" cy="41" r="2"/>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      _svg,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );
  }
}

/// Reusable Credit Card icon matching `assets/icons/item_type_credit_card.svg`.
class CreditCardSvgIcon extends StatelessWidget {
  const CreditCardSvgIcon({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CreditCardItemTypeSvgIcon(size: size);
  }
}

/// Settings — General icon.
class SettingsGeneralSvgIcon extends StatelessWidget {
  const SettingsGeneralSvgIcon({super.key, this.size = 32});

  final double size;

  static const String _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 392.632 392.632">'
      '<path fill="#FFC10D" d="M363.492,333.183L167.161,136.399c-3.103-3.103-4.008-7.822-2.392-11.83c11.442-27.927,5.107-59.733-16.226-81.067c-13.964-13.964-37.56-25.083-64-20.881l21.01,21.075c17.067,17.067,17.131,45.059,0,62.061c-14.222,14.093-40.339,20.428-61.996,0L22.74,84.876c-3.426,22.432,3.491,45.446,19.006,62.255c30.707,33.164,73.956,23.273,82.424,17.907c1.228-0.776,7.176-2.263,11.895,2.392l134.982,135.305l18.23-18.295c4.267-4.267,11.119-4.267,15.451,0c4.267,4.267,4.267,11.119,0,15.451l-18.295,18.295l14.933,14.933l10.925-10.99c4.267-4.267,11.119-4.267,15.451,0c4.267,4.267,4.267,11.119,0,15.451l-10.99,10.925l15.709,15.709c10.667,10.667,24.63,6.335,30.966,0C372.09,355.744,372.09,341.716,363.492,333.183z"/>'
      '<polygon fill="#FFFFFF" points="328.583,150.621 366.272,112.803 306.732,53.07 220.041,31.736 214.999,36.843"/>'
      '<g>'
      '<polygon fill="#56ACE0" points="249.068,101.878 206.272,144.803 238.983,177.449 281.714,134.589"/>'
      '<path fill="#56ACE0" d="M28.946,322.581c-8.857,8.857-10.149,22.303-0.065,32.388c0,0,15.968,16.226,32,1.034l116.299-116.558l-32.711-32.711L28.946,322.581z"/>'
      '</g>'
      '<path fill="#194F82" d="M254.304,192.9l42.731-42.861l23.725,23.79c4.461,4.461,11.442,4.008,15.451,0l53.139-53.333c4.267-4.267,4.267-11.119,0-15.386l-69.301-69.689c-1.422-1.422-3.168-2.392-5.107-2.844L219.266,9.11c-3.685-0.905-7.628,0.129-10.343,2.844l-17.067,17.067c-4.267,4.267-4.267,11.119,0,15.386l41.826,41.956l-42.731,42.861l-3.426-3.426c11.119-34.327,2.263-72.016-23.467-97.81C145.957,9.821,107.621-11.254,59.718,7.041c-3.426,1.293-11.83,9.503-3.556,17.778l34.133,34.263c8.598,8.598,8.598,22.626,0,31.224c-7.887,7.887-21.915,9.115-31.095,0L25.068,56.302C15.5,48.48,8.583,56.56,7.225,59.922C-6.738,94.96,0.567,135.041,25.908,162.128c18.36,19.653,51.911,39.434,99.685,25.729l3.426,3.426L12.785,307.841c-17.002,17.067-16.873,44.671,0,61.867c21.333,21.851,49.713,16.226,63.547,1.681l116.17-116.493l124.574,124.897c13.511,14.158,41.956,19.846,61.802,0c17.067-17.067,17.002-44.8,0-61.867L254.304,192.9z M214.999,36.714l5.042-5.042l86.691,21.333l59.669,59.733l-37.818,37.883L214.999,36.714z M249.068,101.813l32.582,32.776l-42.731,42.861l-32.582-32.776L249.068,101.813z M60.817,356.068c-15.968,15.127-32-1.099-32-1.099c-10.149-10.02-8.792-23.467,0.065-32.388l115.653-115.846l32.582,32.776L60.817,356.068z M363.492,364.407c-6.335,6.335-20.234,10.667-30.966,0l-15.709-15.774l10.99-10.99c4.267-4.267,4.267-11.184,0-15.451c-4.267-4.267-11.184-4.267-15.451,0l-10.925,11.055l-14.933-14.933l18.295-18.295c4.267-4.267,4.267-11.184,0-15.451s-11.184-4.267-15.451,0l-18.23,18.295L136.195,167.558c-4.655-4.655-10.667-3.168-11.895-2.392c-8.404,5.301-51.782,15.192-82.424-17.907c-15.515-16.743-22.432-39.822-19.006-62.255l20.816,20.881c21.657,20.428,47.774,14.093,61.996,0c17.131-17.002,17.067-44.994,0-62.061L84.542,22.686c26.376-4.267,49.972,6.788,64,20.881c21.269,21.333,27.604,53.139,16.226,81.067c-1.681,4.073-0.711,8.727,2.392,11.83l196.331,196.784C372.09,341.845,372.09,355.809,363.492,364.407z"/>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(_svg, width: size, height: size, fit: BoxFit.contain);
  }
}

/// Settings — Security icon.
class SettingsSecuritySvgIcon extends StatelessWidget {
  const SettingsSecuritySvgIcon({super.key, this.size = 32});

  final double size;

  static const String _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 392.517 392.517">'
      '<path fill="#56ACE0" d="M353.834,84.962c-0.065-6.012-4.784-11.184-11.507-11.184c0.388,0,0.776,0,0,0c-69.495,1.487-116.752-30.707-138.861-49.002c-4.202-3.491-10.343-3.491-14.545,0c-22.626,18.747-71.37,50.618-138.473,49.002l0,0c-7.176,0.517-11.313,4.202-11.83,11.184c0.065,72.275,15.321,244.622,154.699,284.897c1.875,0.517,3.943,0.517,5.818,0C338.578,329.584,353.77,157.172,353.834,84.962z"/>'
      '<path fill="#194F82" d="M341.422,51.41c-59.992,1.487-103.37-27.022-123.733-43.895c-12.154-10.02-30.966-10.02-43.055,0C154.4,24.388,111.022,52.962,51.03,51.41h-0.84c-19.717,0.323-33.293,15.127-33.875,33.552c0,77.382,16.873,261.883,170.796,306.295c6.723,1.681,12.8,1.681,18.166,0c153.988-44.412,170.861-228.978,170.925-306.295C376.202,66.99,361.915,51.087,341.422,51.41z M193.382,369.859C53.875,329.584,38.683,157.172,38.618,84.962c0.517-7.046,4.655-10.602,11.83-11.184l0,0c67.103,1.552,115.846-30.19,138.473-49.002c4.202-3.491,10.343-3.491,14.545,0c22.174,18.295,69.495,50.489,138.861,49.002c0.776,0,0.388,0,0,0c6.723,0,11.442,5.172,11.507,11.184c-0.065,72.275-15.321,244.622-154.699,284.897C197.261,370.376,195.127,370.376,193.382,369.859z"/>'
      '<path fill="#FFC10D" d="M185.042,186.327V80.372c-29.737,18.683-61.737,30.707-95.224,35.556c-5.883,0.84-10.02,6.206-9.503,12.154c1.939,20.493,5.107,40.016,9.568,58.182h95.095v0.065H185.042z"/>'
      '<g>'
      '<path fill="#FFFFFF" d="M185.042,319.952V208.566H96.154C113.996,264.291,143.863,301.592,185.042,319.952z"/>'
      '<path fill="#FFFFFF" d="M302.958,115.992c-33.616-4.848-65.681-16.873-95.612-35.62v105.891h95.677c4.396-18.23,7.564-37.689,9.374-58.182C312.913,122.198,308.84,116.832,302.958,115.992z"/>'
      '</g>'
      '<path fill="#FFC10D" d="M207.345,208.566v111.451c41.632-18.36,71.693-55.79,89.471-111.451L207.345,208.566L207.345,208.566z"/>'
      '<g>'
      '<path fill="#194F82" d="M342.327,73.713L342.327,73.713C341.164,73.713,341.81,73.713,342.327,73.713z"/>'
      '<path fill="#194F82" d="M306.125,93.883c-32.194-4.719-62.966-16.614-91.475-35.362c-10.99-7.24-25.859-7.24-36.848,0c-28.444,18.747-59.087,30.707-91.152,35.297c-17.648,2.651-30.125,18.554-28.444,36.331c6.012,64.129,30.384,177.131,125.931,213.527c7.628,2.844,15.774,2.715,24.242,0c96.517-36.655,120.566-149.592,126.255-213.657C336.25,112.372,323.709,96.469,306.125,93.883z M185.042,319.952c-47.192-21.01-74.02-64.388-88.954-111.127h88.954V319.952z M185.042,186.457h-95.16c-4.784-19.846-7.822-39.822-9.503-58.44c-0.517-5.947,3.62-11.313,9.503-12.154c33.487-4.913,65.422-17.002,95.224-35.685v106.279H185.042z M207.345,320.016V208.824h89.535C282.012,255.564,255.119,299.006,207.345,320.016z M303.087,186.457h-95.741V80.307c29.802,18.747,61.996,30.836,95.612,35.685c5.883,0.84,10.02,6.206,9.503,12.024C310.715,146.699,307.871,166.61,303.087,186.457z"/>'
      '</g>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(_svg, width: size, height: size, fit: BoxFit.contain);
  }
}

/// Settings — AutoFill icon.
class SettingsAutoFillSvgIcon extends StatelessWidget {
  const SettingsAutoFillSvgIcon({super.key, this.size = 32});

  final double size;

  static const String _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">'
      '<path fill="#2D527C" d="M191.346,419.646H39.943C17.919,419.646,0,401.727,0,379.704V223.444c0-22.022,17.916-39.938,39.938-39.938H191.35c22.022,0,39.938,17.916,39.938,39.938v111.879c0,7.619-6.176,13.796-13.796,13.796s-13.796-6.176-13.796-13.796V223.444c0-6.808-5.539-12.347-12.347-12.347H39.938c-6.808,0-12.347,5.539-12.347,12.347v156.259c0,6.811,5.54,12.351,12.351,12.351h151.403c7.619,0,13.796,6.176,13.796,13.796S198.965,419.646,191.346,419.646z"/>'
      '<rect x="216.951" y="217.723" fill="#CEE8FA" width="281.252" height="133.059"/>'
      '<g>'
      '<path fill="#2D527C" d="M498.204,364.571H216.958c-7.619,0-13.796-6.176-13.796-13.796V217.718c0-7.619,6.176-13.796,13.796-13.796h281.247c7.619,0,13.796,6.176,13.796,13.796v133.058C512,358.395,505.824,364.571,498.204,364.571z M230.753,336.98h253.655V231.513H230.753V336.98z"/>'
      '<path fill="#2D527C" d="M187.494,203.322c-7.619,0-13.796-6.176-13.796-13.796v-11.528c0-32.011-26.042-58.054-58.054-58.054s-58.054,26.042-58.054,58.054v11.528c0,7.619-6.176,13.796-13.796,13.796S30,197.146,30,189.526v-11.528c0-47.224,38.421-85.645,85.645-85.645s85.645,38.421,85.645,85.645v11.528C201.29,197.146,195.114,203.322,187.494,203.322z"/>'
      '<path fill="#2D527C" d="M289.49,298.043h-19.453c-7.619,0-13.796-6.176-13.796-13.796c0-7.619,6.176-13.796,13.796-13.796h19.453c7.619,0,13.796,6.176,13.796,13.796C303.285,291.867,297.109,298.043,289.49,298.043z"/>'
      '<path fill="#2D527C" d="M367.308,298.043h-19.455c-7.619,0-13.796-6.176-13.796-13.796c0-7.619,6.176-13.796,13.796-13.796h19.455c7.619,0,13.796,6.176,13.796,13.796C381.104,291.867,374.926,298.043,367.308,298.043z"/>'
      '<path fill="#2D527C" d="M445.124,298.043h-19.453c-7.619,0-13.796-6.176-13.796-13.796c0-7.619,6.176-13.796,13.796-13.796h19.453c7.619,0,13.796,6.176,13.796,13.796C458.92,291.867,452.743,298.043,445.124,298.043z"/>'
      '</g>'
      '<circle fill="#CEE8FA" cx="115.649" cy="299.421" r="33.11"/>'
      '<path fill="#2D527C" d="M115.645,346.329c-25.864,0-46.905-21.041-46.905-46.905c0-25.864,21.041-46.905,46.905-46.905s46.905,21.041,46.905,46.905C162.55,325.288,141.508,346.329,115.645,346.329z M115.645,280.11c-10.65,0-19.314,8.664-19.314,19.314c0,10.65,8.664,19.314,19.314,19.314s19.314-8.664,19.314-19.314C134.959,288.774,126.294,280.11,115.645,280.11z"/>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(_svg, width: size, height: size, fit: BoxFit.contain);
  }
}

/// Settings — Backup icon.
class SettingsBackupSvgIcon extends StatelessWidget {
  const SettingsBackupSvgIcon({super.key, this.size = 32});

  final double size;

  static const String _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 56 56">'
      '<g>'
      '<g>'
      '<path fill="#545E73" d="M49.455,8L49.455,8C48.724,3.538,38.281,0,25.5,0S2.276,3.538,1.545,8l0,0H1.5v0.5V20v0.5V21v11v0.5V33v12h0.045c0.731,4.461,11.175,8,23.955,8s23.224-3.539,23.955-8H49.5V33v-0.5V32V21v-0.5V20V8.5V8H49.455z"/>'
      '<g>'
      '<path fill="#38454F" d="M25.5,41c-13.255,0-24-3.806-24-8.5V45h0.045c0.731,4.461,11.175,8,23.955,8s23.224-3.539,23.955-8H49.5V32.5C49.5,37.194,38.755,41,25.5,41z"/>'
      '<path fill="#38454F" d="M1.5,32v0.5c0-0.168,0.018-0.334,0.045-0.5H1.5z"/>'
      '<path fill="#38454F" d="M49.455,32c0.027,0.166,0.045,0.332,0.045,0.5V32H49.455z"/>'
      '</g>'
      '<g>'
      '<path fill="#556080" d="M25.5,29c-13.255,0-24-3.806-24-8.5V33h0.045c0.731,4.461,11.175,8,23.955,8s23.224-3.539,23.955-8H49.5V20.5C49.5,25.194,38.755,29,25.5,29z"/>'
      '<path fill="#556080" d="M1.5,20v0.5c0-0.168,0.018-0.334,0.045-0.5H1.5z"/>'
      '<path fill="#556080" d="M49.455,20c0.027,0.166,0.045,0.332,0.045,0.5V20H49.455z"/>'
      '</g>'
      '<ellipse fill="#91BAE1" cx="25.5" cy="8.5" rx="24" ry="8.5"/>'
      '<g>'
      '<path fill="#8697CB" d="M25.5,17c-13.255,0-24-3.806-24-8.5V21h0.045c0.731,4.461,11.175,8,23.955,8s23.224-3.539,23.955-8H49.5V8.5C49.5,13.194,38.755,17,25.5,17z"/>'
      '<path fill="#8697CB" d="M1.5,8v0.5c0-0.168,0.018-0.334,0.045-0.5H1.5z"/>'
      '<path fill="#8697CB" d="M49.455,8C49.482,8.166,49.5,8.332,49.5,8.5V8H49.455z"/>'
      '</g>'
      '</g>'
      '<g>'
      '<circle fill="#26B999" cx="42.5" cy="44" r="12"/>'
      '<path fill="#FFFFFF" d="M49.071,38.179c-0.455-0.316-1.077-0.204-1.392,0.25l-5.596,8.04l-3.949-3.242c-0.426-0.351-1.057-0.288-1.407,0.139c-0.351,0.427-0.289,1.057,0.139,1.407l4.786,3.929c0.18,0.147,0.404,0.227,0.634,0.227c0.045,0,0.091-0.003,0.137-0.009c0.276-0.039,0.524-0.19,0.684-0.419l6.214-8.929C49.636,39.118,49.524,38.495,49.071,38.179z"/>'
      '</g>'
      '</g>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(_svg, width: size, height: size, fit: BoxFit.contain);
  }
}

/// Settings — About icon.
class SettingsAboutSvgIcon extends StatelessWidget {
  const SettingsAboutSvgIcon({super.key, this.size = 32});

  final double size;

  static const String _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 36 36">'
      '<path fill="#3B88C3" d="M0 4a4 4 0 0 1 4-4h28a4 4 0 0 1 4 4v28a4 4 0 0 1-4 4H4a4 4 0 0 1-4-4V4z"/>'
      '<path fill="#FFF" d="M20.512 8.071c0 1.395-1.115 2.573-2.511 2.573c-1.333 0-2.511-1.209-2.511-2.573c0-1.271 1.178-2.45 2.511-2.45c1.333.001 2.511 1.148 2.511 2.45zm-4.744 6.728c0-1.488.931-2.481 2.232-2.481c1.302 0 2.232.992 2.232 2.481v11.906c0 1.488-.93 2.48-2.232 2.48s-2.232-.992-2.232-2.48V14.799z"/>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(_svg, width: size, height: size, fit: BoxFit.contain);
  }
}

/// Settings — Rate icon.
class SettingsRateSvgIcon extends StatelessWidget {
  const SettingsRateSvgIcon({super.key, this.size = 32});

  final double size;

  static const String _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48">'
      '<g>'
      '<path fill="#FFE57F" d="M23.283,38.607l-10.879,5.709c-1.151,0.602-2.475-0.363-2.262-1.636l2.076-12.097c0.084-0.502-0.082-1.022-0.44-1.379l-8.81-8.562c-0.918-0.9-0.41-2.468,0.854-2.65l12.164-1.768c0.516-0.066,0.957-0.386,1.174-0.842l5.451-11.018c0.556-1.153,2.222-1.153,2.777,0l5.451,11.018c0.217,0.456,0.658,0.775,1.174,0.842l12.164,1.768c1.264,0.183,1.771,1.75,0.854,2.65l-8.81,8.562c-0.358,0.357-0.524,0.877-0.44,1.379l2.076,12.097c0.213,1.273-1.11,2.238-2.262,1.636l-10.879-5.709C24.26,38.367,23.74,38.367,23.283,38.607z"/>'
      '<path fill="#0277BD" d="M36.328,44.998c-0.328,0-0.658-0.079-0.964-0.238l-10.88-5.71c-0.313-0.164-0.656-0.164-0.969,0l-10.879,5.709c-0.703,0.367-1.532,0.308-2.168-0.153c-0.636-0.461-0.949-1.23-0.819-2.009l2.076-12.099c0.057-0.338-0.058-0.699-0.3-0.94L2.62,21.001c-0.564-0.553-0.762-1.363-0.516-2.114c0.243-0.746,0.874-1.278,1.646-1.39l12.163-1.768c0.354-0.046,0.648-0.255,0.795-0.562l5.454-11.024C22.502,3.44,23.207,3,24,3s1.498,0.44,1.839,1.147l5.275,10.662c0.122,0.248,0.021,0.547-0.227,0.67c-0.246,0.121-0.548,0.022-0.67-0.227L24.94,4.586c-0.355-0.737-1.527-0.733-1.879-0.004l-5.453,11.022c-0.289,0.608-0.873,1.028-1.559,1.116L3.895,18.487c-0.399,0.058-0.713,0.324-0.84,0.711c-0.129,0.393-0.03,0.8,0.264,1.088l8.809,8.56c0.479,0.477,0.696,1.156,0.585,1.82l-2.076,12.099c-0.068,0.405,0.089,0.792,0.42,1.032c0.331,0.242,0.749,0.269,1.117,0.076l10.878-5.709c0.604-0.316,1.295-0.316,1.898,0l10.879,5.709c0.367,0.193,0.786,0.164,1.116-0.077c0.331-0.24,0.488-0.627,0.42-1.034l-2.076-12.095c-0.111-0.666,0.106-1.345,0.581-1.818l8.813-8.565c0.293-0.287,0.392-0.693,0.263-1.086c-0.127-0.387-0.44-0.653-0.839-0.711l-11.612-1.688c-0.272-0.04-0.462-0.293-0.423-0.566c0.04-0.274,0.295-0.47,0.567-0.423l11.611,1.688c0.771,0.111,1.402,0.644,1.646,1.39c0.246,0.751,0.049,1.561-0.515,2.112l-8.811,8.563c-0.238,0.237-0.353,0.598-0.296,0.938l2.076,12.095c0.13,0.78-0.184,1.55-0.819,2.011C37.173,44.866,36.753,44.998,36.328,44.998z"/>'
      '<path fill="#FFF8E1" d="M11.129,43.349c-0.028,0-0.057-0.002-0.086-0.007c-0.271-0.046-0.454-0.305-0.408-0.577l2.077-12.101c0.111-0.662-0.109-1.344-0.589-1.823L3.32,20.287c-0.295-0.289-0.394-0.695-0.267-1.087c0.129-0.39,0.442-0.655,0.841-0.713l12.147-1.766c0.693-0.089,1.274-0.504,1.563-1.11l5.458-11.034c0.123-0.249,0.425-0.348,0.67-0.227c0.247,0.123,0.349,0.422,0.227,0.67l-5.455,11.027c-0.432,0.908-1.303,1.533-2.327,1.665l-12.14,1.765l8.786,8.652c0.713,0.711,1.038,1.719,0.874,2.702l-2.077,12.103C11.579,43.177,11.367,43.349,11.129,43.349z"/>'
      '</g>'
      '</svg>';

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(_svg, width: size, height: size, fit: BoxFit.contain);
  }
}

/// Reusable TOTP icon matching `assets/icons/totp.svg`.
class TotpSvgIcon extends StatelessWidget {
  const TotpSvgIcon({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _TotpSvgPainter()),
    );
  }
}

/// Reusable Secure Note icon matching `assets/icons/secure_note.svg`.
class SecureNoteSvgIcon extends StatelessWidget {
  const SecureNoteSvgIcon({super.key, this.size = 24});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _SecureNoteSvgPainter()),
    );
  }
}

/// Reusable Morning greeting icon matching `assets/icons/greeting_morning.svg`.
class GreetingMorningSvgIcon extends StatelessWidget {
  const GreetingMorningSvgIcon({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _GreetingMorningSvgPainter()),
    );
  }
}

/// Reusable Afternoon/Sunset greeting icon matching
/// `assets/icons/greeting_afternoon.svg`.
class GreetingAfternoonSvgIcon extends StatelessWidget {
  const GreetingAfternoonSvgIcon({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _GreetingAfternoonSvgPainter()),
    );
  }
}

/// Reusable Evening/Night greeting icon matching
/// `assets/icons/greeting_evening.svg`.
class GreetingEveningSvgIcon extends StatelessWidget {
  const GreetingEveningSvgIcon({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _GreetingEveningSvgPainter()),
    );
  }
}

/// Time-of-day greeting icon switching between Morning, Afternoon, and Evening.
class GreetingTimeIcon extends StatelessWidget {
  const GreetingTimeIcon({super.key, required this.now, this.size = 38});

  final DateTime now;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hour = now.hour;
    if (hour < 12) {
      return GreetingMorningSvgIcon(size: size);
    }
    if (hour < 18) {
      return GreetingAfternoonSvgIcon(size: size);
    }
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2440),
        borderRadius: BorderRadius.circular(size * 0.22),
      ),
      child: GreetingEveningSvgIcon(size: size * 0.72),
    );
  }
}

/// Reusable Add Item menu icon matching `assets/icons/menu_add_item.svg`.
class MenuAddItemSvgIcon extends StatelessWidget {
  const MenuAddItemSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _MenuAddItemSvgPainter()),
    );
  }
}

/// Reusable Generate Password menu icon matching
/// `assets/icons/menu_generate_password.svg`.
class MenuGeneratePasswordSvgIcon extends StatelessWidget {
  const MenuGeneratePasswordSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _MenuGeneratePasswordSvgPainter()),
    );
  }
}

/// Reusable Settings menu icon matching `assets/icons/menu_settings.svg`.
class MenuSettingsSvgIcon extends StatelessWidget {
  const MenuSettingsSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _MenuSettingsSvgPainter()),
    );
  }
}

/// Reusable Switch Vault menu icon matching `assets/icons/menu_switch_vault.svg`.
class MenuSwitchVaultSvgIcon extends StatelessWidget {
  const MenuSwitchVaultSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _MenuSwitchVaultSvgPainter()),
    );
  }
}

/// Reusable Lock Vault menu icon matching `assets/icons/menu_lock_vault.svg`.
class MenuLockVaultSvgIcon extends StatelessWidget {
  const MenuLockVaultSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _MenuLockVaultSvgPainter()),
    );
  }
}

/// Reusable Save As vault menu icon matching `assets/icons/vault_menu_save_as.svg`.
class VaultMenuSaveAsSvgIcon extends StatelessWidget {
  const VaultMenuSaveAsSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _VaultMenuSaveAsSvgPainter()),
    );
  }
}

/// Reusable Set Default vault menu icon matching
/// `assets/icons/vault_menu_set_default.svg`.
class VaultMenuSetDefaultSvgIcon extends StatelessWidget {
  const VaultMenuSetDefaultSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _VaultMenuSetDefaultSvgPainter()),
    );
  }
}

/// Reusable Duplicate vault menu icon matching
/// `assets/icons/vault_menu_duplicate.svg`.
class VaultMenuDuplicateSvgIcon extends StatelessWidget {
  const VaultMenuDuplicateSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _VaultMenuDuplicateSvgPainter()),
    );
  }
}

/// Reusable Delete/Remove vault menu icon matching
/// `assets/icons/vault_menu_delete.svg`.
class VaultMenuDeleteSvgIcon extends StatelessWidget {
  const VaultMenuDeleteSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _VaultMenuDeleteSvgPainter()),
    );
  }
}

/// Reusable Edit item icon matching `assets/icons/item_edit.svg`.
class ItemEditSvgIcon extends StatelessWidget {
  const ItemEditSvgIcon({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _ItemEditSvgPainter()),
    );
  }
}

// ── Menu Grid Painter ─────────────────────────────────────────────────────────

class _MenuGridSvgPainter extends CustomPainter {
  const _MenuGridSvgPainter();

  static const _cyan = Color(0xFF2EE6E6);
  static const _lightBlue = Color(0xFF32BBFF);
  static const _deepBlue = Color(0xFF2C9FD9);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512.0, size.height / 512.0);

    const radius = Radius.circular(16.696);
    final topLeft = RRect.fromLTRBR(0, 0.001, 233.739, 233.738, radius);
    final topRight = RRect.fromLTRBR(278.261, 0.001, 512, 233.738, radius);
    final bottomLeft = RRect.fromLTRBR(0, 278.262, 233.739, 511.999, radius);
    final bottomRight = RRect.fromLTRBR(278.261, 278.262, 512, 511.999, radius);

    final cyanPaint = Paint()..color = _cyan;
    final lightBluePaint = Paint()..color = _lightBlue;
    final deepBluePaint = Paint()..color = _deepBlue;

    canvas.drawRRect(topLeft, cyanPaint);

    canvas.drawRRect(topRight, lightBluePaint);
    canvas.save();
    canvas.clipRRect(topRight);
    final topRightShade = Path()
      ..moveTo(507.100, 4.901)
      ..lineTo(512, 0)
      ..lineTo(512, 233.738)
      ..lineTo(278.261, 233.738)
      ..lineTo(283.156, 228.845)
      ..close();
    canvas.drawPath(topRightShade, deepBluePaint);
    canvas.restore();

    canvas.drawRRect(bottomLeft, lightBluePaint);
    canvas.save();
    canvas.clipRRect(bottomLeft);
    final bottomLeftShade = Path()
      ..moveTo(228.839, 283.162)
      ..lineTo(233.739, 278.262)
      ..lineTo(233.739, 511.999)
      ..lineTo(0, 511.999)
      ..lineTo(4.895, 507.106)
      ..close();
    canvas.drawPath(bottomLeftShade, deepBluePaint);
    canvas.restore();

    canvas.drawRRect(bottomRight, deepBluePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MenuGridSvgPainter oldDelegate) => false;
}

// ── All Items Painter (`assets/icons/all_items.svg`) ──────────────────────────

class _AllItemsSvgPainter extends CustomPainter {
  const _AllItemsSvgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 390.0, size.height / 390.0);

    final red = Paint()..color = const Color(0xFFFF5023);
    final orange = Paint()..color = const Color(0xFFFF9811);
    final yellow = Paint()..color = const Color(0xFFFFDA44);
    final lightGray = Paint()..color = const Color(0xFFCDCDD0);
    final darkGray = Paint()..color = const Color(0xFFACABB1);

    canvas.drawRect(const Rect.fromLTWH(30, 175, 60, 140), red);
    canvas.drawRect(const Rect.fromLTWH(30, 105, 60, 70), orange);
    canvas.drawRect(const Rect.fromLTWH(30, 35, 60, 70), yellow);

    canvas.drawRect(const Rect.fromLTWH(120, 245.002, 60, 69.998), red);
    canvas.drawRect(const Rect.fromLTWH(120, 145, 60, 100), orange);
    canvas.drawRect(const Rect.fromLTWH(120, 75, 60, 70), yellow);

    canvas.drawRect(const Rect.fromLTWH(210, 215, 60, 100), red);
    canvas.drawRect(const Rect.fromLTWH(210, 105, 60, 110), orange);
    canvas.drawRect(const Rect.fromLTWH(210, 35, 60, 70), yellow);

    canvas.drawRect(const Rect.fromLTWH(300, 245.002, 60, 69.998), red);
    canvas.drawRect(const Rect.fromLTWH(300, 175, 60, 70), orange);
    canvas.drawRect(const Rect.fromLTWH(300, 75.002, 60, 99.998), yellow);

    canvas.drawRect(const Rect.fromLTWH(0, 315, 195, 40), lightGray);
    canvas.drawRect(const Rect.fromLTWH(195, 315, 195, 40), darkGray);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AllItemsSvgPainter oldDelegate) => false;
}

// ── Credit Card Painter (`assets/icons/credit_card.svg`) ──────────────────────

class _CreditCardSvgPainter extends CustomPainter {
  const _CreditCardSvgPainter();

  static final _cardBody = _parseSvgPath(
    'M4 5a4 4 0 0 0-4 4v18a4 4 0 0 0 4 4h28a4 4 0 0 0 4-4V9s0-4-4-4H4z',
  );
  static final _magStripe = _parseSvgPath('M0 10h36v5H0z');
  static final _sigStrip = _parseSvgPath('M4 19h28v6H4z');
  static final _signature = _parseSvgPath(
    'M19 24c-1.703 0-2.341-1.21-2.469-1.801c-.547.041-1.08.303-1.805.764C13.961 23.449 13.094 24 12 24c-1.197 0-1.924-.675-2-2c-.003-.056.038-.188.021-.188c-1.858 0-3.202 1.761-3.215 1.779a.997.997 0 0 1-1.397.215a1 1 0 0 1-.215-1.398C5.271 22.303 7.11 20 10 20c1.937 0 2.048 1.375 2.078 1.888l.007.109c.486-.034.991-.354 1.57-.723c.961-.61 2.153-1.371 3.75-.962c.871.223 1.007 1.031 1.059 1.336c.013.076.032.19.049.226c.007 0 .146.091.577.13c.82.075 1.721-.279 2.675-.653c.988-.388 2.01-.788 3.111-.788c3.389 0 4.767 1.635 4.913 1.821a1 1 0 1 1-1.575 1.232c-.024-.027-.93-1.054-3.337-1.054c-.723 0-1.528.315-2.381.649c-1.009.396-2.434.789-3.496.789z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 36.0, size.height / 36.0);

    canvas.drawPath(_cardBody, Paint()..color = const Color(0xFFFFAC33));
    canvas.drawPath(_magStripe, Paint()..color = const Color(0xFF292F33));
    canvas.drawPath(_sigStrip, Paint()..color = const Color(0xFFF4F7F9));
    canvas.drawPath(_signature, Paint()..color = const Color(0xFF8899A6));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CreditCardSvgPainter oldDelegate) => false;
}

// ── TOTP Painter (`assets/icons/totp.svg`) ────────────────────────────────────

class _TotpSvgPainter extends CustomPainter {
  const _TotpSvgPainter();

  static final _layers = <(Color, List<Path>, List<Rect>)>[
    (
      const Color(0xFFFF7D00),
      [
        _parseSvgPath(
          'M377.429,238.933H134.57c-13.055,0-23.638,10.583-23.638,23.638l0,0v200.192c0,13.055,10.583,23.638,23.638,23.638l0,0h242.858c13.055,0,23.638-10.583,23.638-23.638l0,0V262.571C401.066,249.516,390.484,238.933,377.429,238.933L377.429,238.933z M384,418.133V460.8c0,4.713-3.821,8.533-8.534,8.533H268.118l-6.059,6.059c-1.61,1.597-3.79,2.488-6.059,2.474h-0.854c-2.548-0.279-4.835-1.69-6.23-3.84l-3.157-4.693h-89.429c-15.6,0.047-28.284-12.56-28.331-28.16c0-0.057,0-0.114,0-0.171V264.533c0-4.713,3.821-8.534,8.534-8.534h88.832c18.836-11.385,42.433-11.385,61.269,0h68.267c16.071,0,29.099,13.028,29.099,29.099v133.035H384z',
        ),
      ],
      const [],
    ),
    (
      const Color(0xFFFF9900),
      [
        _parseSvgPath(
          'M384,285.098v133.035h-17.067v34.133H332.8v17.067h-64.682l28.075-28.075c3.346-3.319,3.368-8.722,0.049-12.068c-0.017-0.017-0.033-0.033-0.049-0.049l-11.093-11.008l11.093-11.008c3.346-3.319,3.368-8.722,0.049-12.068c-0.017-0.017-0.033-0.033-0.049-0.049L281.6,380.502v-19.371c20.834-9.882,34.119-30.872,34.133-53.93c0.13-2.017,0.13-4.041,0-6.059c0-1.878-0.426-3.669-0.768-5.461v-1.28l-1.621-4.267c-1.118-3.587-2.547-7.07-4.267-10.411c-0.331-0.774-0.731-1.516-1.195-2.219l-0.683-0.939c-1.034-1.913-2.264-3.716-3.669-5.376l0,0c-0.716-0.98-1.485-1.92-2.304-2.816c-0.796-0.911-1.65-1.849-2.56-2.816c-0.846-0.919-1.759-1.775-2.73-2.56c-0.874-0.87-1.816-1.669-2.816-2.389l0,0c-2.021-1.687-4.159-3.227-6.4-4.608h68.267C371.024,256.047,384,269.061,384,285.098z',
        ),
        _parseSvgPath(
          'M179.2,273.066v-17.067h46.08c-2.038,1.179-3.979,2.52-5.802,4.011l0,0c-1.001,0.72-1.942,1.52-2.816,2.389c-0.971,0.786-1.884,1.641-2.73,2.56c-0.911,0.91-1.763,1.849-2.56,2.816c-0.866,0.854-1.638,1.798-2.304,2.816l0,0c-1.405,1.66-2.635,3.462-3.669,5.376l-0.683,1.109c-0.464,0.703-0.863,1.445-1.195,2.219c-1.72,3.341-3.147,6.824-4.267,10.411l-1.024,4.096v1.28c0,1.792-0.598,3.584-0.768,5.461c-0.557,2.188-0.956,4.412-1.195,6.656c0.015,23.058,13.3,44.048,34.133,53.93v82.603c-0.004,1.702,0.501,3.366,1.45,4.778l13.91,20.821h-89.429c-15.6,0.047-28.284-12.56-28.331-28.16c0-0.057,0-0.115,0-0.171v-133.8h17.067v-34.133H179.2z',
        ),
      ],
      const [],
    ),
    (
      const Color(0xFFFFF8EF),
      [
        _parseSvgPath(
          'M255.999,51.2c-47.128,0-85.333,38.205-85.333,85.333v85.333h-25.6v-85.333c0-61.267,49.667-110.934,110.934-110.934s110.934,49.667,110.934,110.934v85.333h-25.6v-85.333C341.334,89.405,303.128,51.2,255.999,51.2z',
        ),
        _parseSvgPath(
          'M255.999,324.267c14.139,0,25.6-11.462,25.6-25.6c0-14.139-11.462-25.6-25.6-25.6c-14.139,0-25.6,11.462-25.6,25.6C230.4,312.805,241.862,324.267,255.999,324.267z M213.333,307.199c-0.014-23.564,19.078-42.678,42.642-42.691c23.564-0.014,42.678,19.078,42.691,42.642c0.01,18.079-11.375,34.203-28.416,40.241c-3.412,1.193-5.703,4.407-5.717,8.021v28.586c-0.013,2.268,0.877,4.449,2.474,6.059l11.093,11.008l-11.093,11.008c-3.346,3.319-3.368,8.722-0.049,12.068c0.017,0.017,0.033,0.033,0.049,0.049l11.093,11.008l-20.736,20.736l-9.899-14.763v-85.76c-0.015-3.615-2.305-6.828-5.717-8.021C224.725,341.359,213.344,325.262,213.333,307.199z',
        ),
      ],
      const [],
    ),
    (
      const Color(0xFFE0CBB5),
      [
        _parseSvgPath(
          'M349.866,221.866v-85.333c0-51.842-42.025-93.867-93.867-93.867s-93.867,42.025-93.867,93.867v85.333h-8.534v-85.333c0-56.554,45.846-102.4,102.4-102.4s102.4,45.846,102.4,102.4v85.333H349.866z',
        ),
      ],
      const [],
    ),
    (
      const Color(0xFF42210B),
      [
        _parseSvgPath(
          'M494.933,341.334V332.8H486.4v8.534H494.933z M503.466,358.4h-25.6c-4.713,0-8.534-3.821-8.534-8.534v-25.599c0-4.713,3.821-8.534,8.534-8.534h25.6c4.713,0,8.533,3.821,8.533,8.534v25.6C512,354.58,508.179,358.4,503.466,358.4z',
        ),
        _parseSvgPath(
          'M494.933,477.867v-8.534H486.4v8.534H494.933z M503.466,494.933h-25.6c-4.713,0-8.534-3.821-8.534-8.534v-25.6c0-4.713,3.821-8.534,8.534-8.534h25.6c4.713,0,8.533,3.821,8.533,8.534v25.6C512,491.113,508.179,494.933,503.466,494.933z',
        ),
        _parseSvgPath(
          'M460.8,170.666h25.6c4.713,0,8.534,3.821,8.534,8.534v25.6c0,4.713-3.821,8.534-8.534,8.534h-25.6c-4.713,0-8.534-3.821-8.534-8.534v-25.6C452.266,174.487,456.087,170.666,460.8,170.666z M477.867,196.267v-8.534h-8.534v8.534H477.867z',
        ),
        _parseSvgPath(
          'M460.8,273.066v-8.534h-8.534v8.534H460.8z M469.333,290.133h-25.6c-4.713,0-8.534-3.821-8.534-8.533v-25.6c0-4.713,3.821-8.534,8.534-8.534h25.6c4.713,0,8.534,3.821,8.534,8.534v25.6C477.867,286.313,474.046,290.133,469.333,290.133z',
        ),
        _parseSvgPath(
          'M460.8,409.6v-8.534h-8.534v8.534H460.8z M469.333,426.667h-25.6c-4.713,0-8.534-3.821-8.534-8.533v-25.6c0-4.713,3.821-8.534,8.534-8.534h25.6c4.713,0,8.534,3.821,8.534,8.534v25.6C477.867,422.846,474.046,426.667,469.333,426.667z',
        ),
        _parseSvgPath(
          'M426.667,128v-8.534h-8.533V128H426.667z M443.733,110.934v25.6c0,4.713-3.821,8.534-8.534,8.534h-25.6c-4.713,0-8.534-3.821-8.534-8.534v-25.6c0-4.713,3.821-8.534,8.534-8.534h25.6C439.913,102.4,443.733,106.22,443.733,110.934z',
        ),
        _parseSvgPath(
          'M375.467,469.333H332.8v-17.067h34.133v-34.133H384V460.8C384,465.512,380.179,469.333,375.467,469.333z',
        ),
        _parseSvgPath(
          'M281.6,196.267v-8.534h-8.534v8.534H281.6z M290.133,170.666c4.713,0,8.534,3.821,8.534,8.534v25.6c0,4.713-3.821,8.534-8.534,8.534h-25.6c-4.713,0-8.534-3.821-8.534-8.534v-25.6c0-4.713,3.821-8.534,8.534-8.534H290.133z',
        ),
        _parseSvgPath(
          'M264.533,298.667c0-4.713-3.821-8.534-8.534-8.534c-4.713,0-8.534,3.821-8.534,8.534s3.821,8.534,8.534,8.534C260.713,307.2,264.533,303.38,264.533,298.667z M255.999,273.066c14.139,0,25.6,11.462,25.6,25.6c0,14.139-11.462,25.6-25.6,25.6c-14.139,0-25.6-11.462-25.6-25.6C230.4,284.528,241.862,273.066,255.999,273.066z',
        ),
        _parseSvgPath(
          'M238.933,119.466h-8.534V128h8.534V119.466z M247.467,145.067h-25.6c-4.713,0-8.534-3.821-8.534-8.534v-25.6c0-4.713,3.821-8.534,8.534-8.534h25.6c4.713,0,8.534,3.821,8.534,8.534v25.6C255.999,141.246,252.179,145.067,247.467,145.067z',
        ),
        _parseSvgPath(
          'M179.2,255.999v17.067h-34.133v34.133H128v-42.667c0-4.713,3.821-8.534,8.534-8.534H179.2V255.999z',
        ),
        _parseSvgPath(
          'M255.999,68.267c-37.703,0-68.267,30.564-68.267,68.267v85.333h136.534v-85.333C324.267,98.83,293.702,68.267,255.999,68.267z M128,136.533c0-70.692,57.308-128,128-128s128,57.308,128,128v86.016c19.646,3.178,34.095,20.121,34.133,40.022v200.192c-0.047,22.46-18.243,40.657-40.704,40.704H134.57c-22.46-0.047-40.657-18.243-40.704-40.704V262.571c0.038-19.901,14.487-36.844,34.133-40.022v-86.016H128z M255.999,25.6c-61.267,0-110.934,49.667-110.934,110.934v85.333h25.6v-85.333c0-47.128,38.205-85.333,85.333-85.333s85.333,38.205,85.333,85.333v85.333h25.6v-85.333C366.933,75.266,317.266,25.6,255.999,25.6z M255.999,238.933H134.57c-13.055,0-23.638,10.583-23.638,23.638l0,0v200.192c0,13.055,10.583,23.638,23.638,23.638l0,0h242.858c13.055,0,23.638-10.583,23.638-23.638l0,0V262.571c0-13.055-10.583-23.638-23.638-23.638l0,0H255.999z',
        ),
        _parseSvgPath(
          'M93.867,128v-8.534h-8.534V128H93.867z M110.934,110.934v25.6c0,4.713-3.821,8.534-8.534,8.534H76.8c-4.713,0-8.534-3.821-8.534-8.534v-25.6c0-4.713,3.821-8.534,8.534-8.534h25.6C107.113,102.4,110.934,106.22,110.934,110.934z',
        ),
        _parseSvgPath(
          'M59.734,273.066v-8.534H51.2v8.534H59.734z M68.267,290.133H42.667c-4.713,0-8.534-3.821-8.534-8.533v-25.6c0-4.713,3.821-8.534,8.534-8.534h25.6c4.713,0,8.534,3.821,8.534,8.534v25.6C76.8,286.313,72.98,290.133,68.267,290.133z',
        ),
        _parseSvgPath(
          'M59.734,409.6v-8.534H51.2v8.534H59.734z M42.667,384h25.6c4.713,0,8.534,3.821,8.534,8.534v25.6c0,4.713-3.821,8.533-8.534,8.533h-25.6c-4.713,0-8.534-3.821-8.534-8.533v-25.6C34.133,387.82,37.954,384,42.667,384z',
        ),
        _parseSvgPath(
          'M42.667,196.267v-8.534h-8.534v8.534H42.667z M25.6,170.666h25.6c4.713,0,8.534,3.821,8.534,8.534v25.6c0,4.713-3.821,8.534-8.534,8.534H25.6c-4.713,0-8.534-3.821-8.534-8.534v-25.6C17.067,174.487,20.887,170.666,25.6,170.666z',
        ),
        _parseSvgPath(
          'M25.6,341.334V332.8h-8.534v8.534H25.6z M42.667,324.267v25.6c0,4.713-3.821,8.534-8.534,8.534H8.534c-4.713,0-8.534-3.821-8.534-8.534v-25.6c0-4.713,3.821-8.534,8.534-8.534h25.6C38.847,315.733,42.667,319.554,42.667,324.267z',
        ),
        _parseSvgPath(
          'M25.6,477.867v-8.534h-8.534v8.534H25.6z M42.667,460.8v25.6c0,4.713-3.821,8.534-8.534,8.534H8.534c-4.713,0-8.534-3.821-8.534-8.534v-25.6c0-4.713,3.821-8.534,8.534-8.534h25.6C38.847,452.266,42.667,456.087,42.667,460.8z',
        ),
        _parseSvgPath(
          'M212.677,306.095c0.01,18.363,11.581,34.729,28.89,40.862c3.469,1.213,5.798,4.48,5.813,8.155V442.3l10.064,15.008l21.081-21.082l-11.278-11.192c-3.402-3.374-3.425-8.867-0.05-12.269c0.017-0.017,0.034-0.034,0.05-0.05l11.278-11.192l-11.278-11.192c-1.624-1.637-2.529-3.853-2.516-6.159v-29.063c0.015-3.675,2.343-6.942,5.813-8.155c22.581-8.001,34.4-32.794,26.399-55.374c-8.001-22.581-32.794-34.4-55.374-26.399C224.242,271.323,212.667,287.714,212.677,306.095z M230.028,360.924c-21.18-10.047-34.687-31.387-34.702-54.829c-0.132-2.051-0.132-4.108,0-6.159c0-1.908,0.78-6.854,0.78-6.854s0.751-3.131,1.041-4.164c1.032-3.678,5.119-12.059,5.552-12.84l0.694-1.128c1.082-1.927,2.33-3.755,3.73-5.465l0,0c0.728-0.997,1.51-1.952,2.342-2.863c0.752-0.925,1.619-1.88,2.602-2.863l2.777-2.602l2.863-2.429l0,0c2.256-1.731,4.632-3.297,7.114-4.685l0,0c19.15-11.575,43.14-11.575,62.291,0l0,0c2.083,1.301,4.078,2.69,5.986,4.078l0,0l2.863,2.429l2.776,2.602c0.983,0.925,1.85,1.88,2.602,2.863c0.832,0.912,1.614,1.867,2.342,2.863l0,0c1.4,1.71,2.649,3.539,3.73,5.465l0.694,1.128c0.434,0.78,0.867,1.474,1.215,2.256c1.749,3.396,3.2,6.938,4.337,10.584c0,0,3.123,9.58,3.123,17.785c-0.016,23.442-13.522,44.783-34.702,54.829v19.693l14.835,14.749c3.402,3.374,3.425,8.867,0.05,12.269c-0.017,0.017-0.034,0.034-0.05,0.05l-11.278,11.192l11.278,11.192c3.402,3.374,3.425,8.867,0.05,12.269c-0.017,0.017-0.034,0.034-0.05,0.05l-28.542,28.542l-6.159,6.159c-1.637,1.624-3.853,2.529-6.159,2.516h-0.867c-2.59-0.285-4.916-1.717-6.333-3.904l-3.21-4.772l-14.141-21.255c-0.948-1.411-1.462-3.071-1.474-4.772v-83.982H230.028z',
        ),
      ],
      const [
        Rect.fromLTWH(494.933, 384.002, 17.067, 42.667),
        Rect.fromLTWH(494.933, 247.467, 17.067, 42.667),
        Rect.fromLTWH(460.802, 102.404, 17.067, 42.667),
        Rect.fromLTWH(435.199, 452.264, 17.067, 42.667),
        Rect.fromLTWH(435.199, 315.729, 17.067, 42.667),
        Rect.fromLTWH(418.133, 170.666, 17.067, 42.667),
        Rect.fromLTWH(273.07, 102.404, 17.067, 42.667),
        Rect.fromLTWH(221.863, 170.666, 17.067, 42.667),
        Rect.fromLTWH(76.8, 170.666, 17.067, 42.667),
        Rect.fromLTWH(59.734, 452.264, 17.067, 42.667),
        Rect.fromLTWH(59.734, 315.729, 17.067, 42.667),
        Rect.fromLTWH(34.133, 102.404, 17.067, 42.667),
        Rect.fromLTWH(0, 384.002, 17.067, 42.667),
        Rect.fromLTWH(0, 247.467, 17.067, 42.667),
      ],
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512.0, size.height / 512.0);

    for (final (color, paths, rects) in _layers) {
      final paint = Paint()..color = color;
      for (final path in paths) {
        canvas.drawPath(path, paint);
      }
      for (final rect in rects) {
        canvas.drawRect(rect, paint);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TotpSvgPainter oldDelegate) => false;
}

// ── Secure Note Painter (`assets/icons/secure_note.svg`) ──────────────────────

class _SecureNoteSvgPainter extends CustomPainter {
  const _SecureNoteSvgPainter();

  static final _notePaper = _polygonPath(const [
    Offset(388.047, 357.188),
    Offset(127.833, 398.741),
    Offset(94.285, 193.224),
    Offset(354.498, 151.672),
  ]);
  static final _shortLine = _polygonPath(const [
    Offset(259.274, 327.116),
    Offset(147.332, 345.001),
    Offset(145.266, 332.156),
    Offset(257.212, 314.27),
  ]);
  static final _pinNeedle = _polygonPath(const [
    Offset(225.104, 201.572),
    Offset(219.069, 163.983),
    Offset(231.824, 163.983),
    Offset(225.617, 201.572),
  ]);
  static final _pinBody = _polygonPath(const [
    Offset(197.348, 72.384),
    Offset(199.514, 76.119),
    Offset(213.269, 88.672),
    Offset(206.41, 138.943),
    Offset(209.045, 161.902),
    Offset(218.871, 167.477),
    Offset(237.523, 167.934),
    Offset(251.207, 159.975),
    Offset(242.257, 145.513),
    Offset(237.171, 90.741),
    Offset(237.433, 83.254),
    Offset(249.669, 75.793),
    Offset(251.162, 71.98),
  ]);
  static final _pinShade = _parseSvgPath(
    'M248.019,164.787c-4.572,3.027-10.174,4.992-16.292,5.658l-2.058,0.176c-0.236,0.019-0.464,0.052-0.7,0.052l-1.89,0.056c-3.753-0.019-7.379-0.513-10.72-1.493c-12.524-3.633-21.549-13.351-21.717-24.879c-0.086-6.466,3.308-7.809,9.672-11.977l7.431-43.064c-6.028-2.043-10.802-8.947-13.246-14.196c8.254,6.881,17.957,8.52,24.89,8.587c0.236,1.74,0.883,6.687,0.909,7.416c4.426,0.015,8.093-0.636,10.642-1.336l0.007-0.026l1.216-7.607c5.422-1.392,10.174-3.633,13.497-6.357c-1.998,4.501-5.28,9.946-9.47,11.966c0,0,5.339,30.581,7.465,43.393c6.881,3.948,12.584,5.616,12.685,12.295C260.475,152.043,255.63,159.751,248.019,164.787z M235.072,91.138c-2.623,0.7-6.309,1.343-10.754,1.325l-0.296,58.993c1.916,0.172,3.847,0.239,5.736,0.086c4.015-0.337,7.633-1.5,10.6-3.3L235.072,91.138z M248.681,160.686l-7.903-11.139c-3.102,1.815-6.806,2.986-10.907,3.33c-1.983,0.168-4.007,0.079-6.028-0.101l-5.729,12.561l-0.041,0.094c3.094,0.606,6.357,0.913,9.744,0.868c7.936-0.116,15.195-2.14,20.834-5.422L248.681,160.686z M227.346,82.259c-6.941,0.509-20.041-0.116-29.998-9.875c-0.651-1.25-1.055-2.552-1.07-3.914c-0.019-1.474,0.378-2.904,1.096-4.269c3.356-6.238,14.002-10.889,26.686-11.076c12.685-0.168,23.453,4.198,26.971,10.331c0.778,1.343,1.205,2.765,1.231,4.243c0.019,1.482-0.37,2.919-1.104,4.284c-0.079,0.228-0.187,0.505-0.281,0.745C246.709,77.653,237.22,81.54,227.346,82.259z',
  );

  static Float64List _svgMatrix(
    double a,
    double b,
    double c,
    double d,
    double e,
    double f,
  ) => Float64List.fromList(<double>[
    a, b, 0, 0,
    c, d, 0, 0,
    0, 0, 1, 0,
    e, f, 0, 1,
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 471.836, size.height / 471.836);

    canvas.drawCircle(
      const Offset(235.918, 235.918),
      235.918,
      Paint()..color = const Color(0xFFF2BE3E),
    );
    canvas.drawPath(_notePaper, Paint()..color = const Color(0xFFF2EF8F));

    final linePaint = Paint()..color = const Color(0xFF988534);
    for (final (rect, matrix) in [
      (
        const Rect.fromLTWH(128.465, 216.567, 205.627, 13.01),
        _svgMatrix(-0.9875, 0.1578, -0.1578, -0.9875, 494.8586, 406.8546),
      ),
      (
        const Rect.fromLTWH(134.327, 248.674, 205.624, 13.003),
        _svgMatrix(-0.9875, 0.1577, -0.1577, -0.9875, 511.55, 469.7617),
      ),
      (
        const Rect.fromLTWH(139.693, 282.815, 205.631, 13.01),
        _svgMatrix(-0.9875, 0.1577, -0.1577, -0.9875, 527.6082, 536.7776),
      ),
    ]) {
      canvas.save();
      canvas.transform(matrix);
      canvas.drawRect(rect, linePaint);
      canvas.restore();
    }
    canvas.drawPath(_shortLine, linePaint);

    canvas.drawPath(_pinNeedle, Paint()..color = const Color(0xFF7D8880));
    canvas.drawPath(_pinBody, Paint()..color = const Color(0xFFF06668));
    canvas.drawPath(_pinShade, Paint()..color = const Color(0xFFE84849));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SecureNoteSvgPainter oldDelegate) => false;
}

// ── Greeting Painters ─────────────────────────────────────────────────────────

class _GreetingMorningSvgPainter extends CustomPainter {
  const _GreetingMorningSvgPainter();

  static final _sky = _parseSvgPath(
    'M32 0H4a4 4 0 0 0-4 4v19h36V4a4 4 0 0 0-4-4z',
  );
  static final _sunRays = _parseSvgPath(
    'M32.114 18.736c1.587-.451 1.587-1.147.001-1.599l-.559-.154L31 16.82v.005l-2.94-.891L30.383 14h-.014l.493-.322l.497-.359c1.291-1.023 1.008-1.686-.629-1.498l-.636.089l-.632.09h-.002l-2.979.339l1.77-3.18l.309-.558c.802-1.44.281-1.963-1.158-1.163l-.558.282l-.556.28h-.002L23.66 9.489L24 6.543V6.54l.08-.632l.077-.638c.188-1.634-.492-1.915-1.516-.623l-.394.499l-2.257 2.85l-.819-2.881l-.002-.005l-.348-1.225c-.451-1.587-1.19-1.587-1.642 0l-.174.612l-.174.613l-.821 2.886l-1.861-2.35l-.001-.001l-.395-.499l-.397-.501c-1.023-1.29-1.704-1.007-1.515.629l.074.634l.073.632v.001l.346 2.979l-3.177-1.77l-.557-.31c-1.441-.803-1.963-.281-1.161 1.16l.31.556l1.77 3.177l-2.979-.346h-.001l-.632-.073l-.635-.074c-1.636-.189-1.918.492-.629 1.515l.501.397l.499.395l.001.001l2.35 1.861l-2.884.822l-.612.174l-.612.174c-1.587.452-1.587 1.19 0 1.642l1.225.348l.004.002l2.881.819l-2.851 2.258l-.499.396c-1.292 1.023-1.011 1.705.623 1.517l.638-.08l.632-.081h.002l2.948-.34L8 26.286v.002l-.28.556l-.296.558c-.8 1.44-.271 1.96 1.169 1.158l.56-.309l3.185-1.77L12 29.46v.002l-.08.632l-.077.635c-.189 1.637.491 1.918 1.514.627l.396-.5l.395-.5l1.862-2.352l.82 2.885v.001l.174.612l.175.613c.452 1.586 1.105 1.586 1.557-.001L19 30.89v-.004l.905-2.882l1.905 2.352l.416.5l.407.5c1.022 1.29 1.71 1.01 1.521-.625l-.078-.637l-.076-.633v-.003l-.34-2.947L26.284 28h.002l.557.28l.558.295c1.44.803 1.963.272 1.16-1.167l-.28-.561L28 26.29v-.002l-1.489-2.628l2.947.34h.003l.633.08l.637.077c1.635.189 1.915-.492.625-1.515l-.5-.396l-.5-.395l-2.352-1.947L30.886 19h.004l1.224-.264z',
  );
  static final _water = _parseSvgPath(
    'M0 22v10a4 4 0 0 0 4 4h28a4 4 0 0 0 4-4V22H0z',
  );
  static final _waves = _parseSvgPath(
    'M22 28c-1.979 0-3.25-.749-4-1.437c-.75.688-2.021 1.437-4 1.437c-3.577 0-4.842-2.448-4.895-2.553a1 1 0 0 1 1.783-.905C10.934 24.624 11.722 26 14 26c2.298 0 3.08-1.4 3.112-1.46c.177-.328.503-.524.899-.533a1 1 0 0 1 .883.546C18.92 24.6 19.701 26 22 26s3.08-1.4 3.112-1.46c.26-.481.859-.673 1.345-.42a.993.993 0 0 1 .438 1.327C26.843 25.552 25.577 28 22 28zm4 6c-1.979 0-3.25-.749-4-1.437c-.75.688-2.021 1.437-4 1.437s-3.25-.749-4-1.437c-.75.688-2.021 1.437-4 1.437c-3.577 0-4.842-2.448-4.895-2.553a1 1 0 0 1 1.783-.905C6.934 30.624 7.722 32 10 32c2.298 0 3.08-1.4 3.112-1.46a1.02 1.02 0 0 1 .899-.533a1 1 0 0 1 .883.546C14.92 30.6 15.702 32 18 32c2.299 0 3.08-1.4 3.112-1.46c.177-.328.53-.541.899-.533a1 1 0 0 1 .883.546C22.92 30.6 23.701 32 26 32s3.08-1.4 3.112-1.46c.26-.481.86-.673 1.345-.42a.993.993 0 0 1 .438 1.327C30.843 31.552 29.577 34 26 34z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 36.0, size.height / 36.0);

    canvas.drawPath(_sky, Paint()..color = const Color(0xFFFFCC4D));
    canvas.drawPath(_sunRays, Paint()..color = const Color(0xFFF4900C));
    canvas.drawCircle(
      const Offset(18, 18),
      9.63,
      Paint()..color = const Color(0xFFFFE8B6),
    );
    canvas.drawPath(_water, Paint()..color = const Color(0xFF226699));
    canvas.drawPath(_waves, Paint()..color = const Color(0xFF3B88C3));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GreetingMorningSvgPainter oldDelegate) => false;
}

class _GreetingAfternoonSvgPainter extends CustomPainter {
  const _GreetingAfternoonSvgPainter();

  static final _sky = _parseSvgPath(
    'M32 0H4a4 4 0 0 0-4 4v28h36V4a4 4 0 0 0-4-4z',
  );
  static final _sunRays = _parseSvgPath(
    'M32.114 16.736c1.587-.451 1.587-1.147.001-1.599l-.559-.154L31 14.82v.005l-2.94-.891L30.383 12h-.014l.493-.322l.497-.359c1.291-1.023 1.008-1.686-.629-1.498l-.636.089l-.632.09h-.002l-2.979.339l1.77-3.18l.309-.558c.802-1.44.281-1.963-1.158-1.163l-.558.282l-.556.28h-.002L23.66 7.489L24 4.542v-.003l.08-.632l.077-.638c.188-1.634-.492-1.915-1.516-.623l-.394.499l-2.257 2.851l-.819-2.881l-.002-.005l-.348-1.225c-.451-1.587-1.19-1.587-1.642 0l-.174.612l-.174.613l-.821 2.886l-1.861-2.35l-.001-.001l-.395-.499l-.397-.501c-1.023-1.29-1.704-1.007-1.515.629l.074.634l.073.632v.001l.346 2.979l-3.177-1.77l-.557-.311c-1.441-.802-1.963-.28-1.161 1.161l.31.556l1.77 3.177l-2.979-.346h-.001l-.632-.073l-.635-.074c-1.636-.189-1.918.492-.629 1.515l.501.397l.499.395l.001.001l2.35 1.861l-2.884.822l-.612.174l-.612.174c-1.587.452-1.587 1.19 0 1.642l1.225.348l.004.002l2.881.819l-2.851 2.258l-.499.396c-1.292 1.023-1.011 1.705.623 1.517l.638-.08l.632-.081h.002l2.948-.34L8 24.286v.002l-.28.556l-.296.559c-.8 1.44-.271 1.96 1.169 1.158l.56-.309l3.185-1.77L12 27.46v.002l-.08.632l-.077.635c-.189 1.637.491 1.918 1.514.627l.396-.5l.395-.5l1.862-2.352l.82 2.885v.001l.174.612l.175.613c.452 1.586 1.105 1.586 1.557-.001L19 28.89v-.004l.905-2.882l1.905 2.352l.416.5l.407.5c1.022 1.29 1.71 1.01 1.521-.625l-.078-.637l-.076-.633v-.003l-.34-2.947L26.284 26h.002l.557.28l.558.295c1.44.803 1.963.273 1.16-1.167l-.28-.56L28 24.29v-.002l-1.489-2.628l2.947.34h.003l.633.08l.637.077c1.635.188 1.915-.492.625-1.515l-.5-.395l-.5-.395l-2.352-1.947L30.886 17h.004l1.224-.264z',
  );
  static final _backBuildings = _parseSvgPath(
    'M10 36V15l4-4h2l4 4v21zm23-17c0-1-1-1-1-1h-7s-1 0-1 1v17h9V19z',
  );
  static final _frontBuildings = _parseSvgPath(
    'M28 25c0-1-1-1-1-1h-8c-1 0-1 1-1 1v11h10V25zm-17 2H6v-5s0-1-1-1H0v11a4 4 0 0 0 4 4h8v-8s0-1-1-1zm21 4c-1 0-1 1-1 1v4h1a4 4 0 0 0 4-4v-1h-4z',
  );
  static final _windows = _parseSvgPath(
    'M8 29h2v2H8zm-2 4h2v2H6zm10-16h2v2h-2zm0 4h2v2h-2zm-2 4h2v2h-2zm10 1h2v2h-2zm-2 4h2v2h-2zm7-10h2v2h-2zm0 4h2v2h-2z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 36.0, size.height / 36.0);

    canvas.drawPath(_sky, Paint()..color = const Color(0xFFFFCC4D));
    canvas.drawPath(_sunRays, Paint()..color = const Color(0xFFF4900C));
    canvas.drawCircle(
      const Offset(18, 16),
      9.63,
      Paint()..color = const Color(0xFFFFE8B6),
    );
    canvas.drawPath(_backBuildings, Paint()..color = const Color(0xFF485359));
    canvas.drawPath(_frontBuildings, Paint()..color = const Color(0xFF292F33));
    canvas.drawPath(_windows, Paint()..color = const Color(0xFFFFCC4D));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GreetingAfternoonSvgPainter oldDelegate) =>
      false;
}

class _GreetingEveningSvgPainter extends CustomPainter {
  const _GreetingEveningSvgPainter();

  static final _moon = _parseSvgPath(
    'M564 72C290 50 72 264 72 532c0 248 200 420 440 420 184 0 348-112 428-278-150 56-316 16-420-100-120-132-118-364 44-502z',
  );
  static final _blueStar = _parseSvgPath(
    'M778 92q12 0 16 16l18 52q4 12 16 16l52 18q16 4 16 16t-16 16l-52 18q-12 4-16 16l-18 52q-4 16-16 16t-16-16l-18-52q-4-12-16-16l-52-18q-16-4-16-16t16-16l52-18q12-4 16-16l18-52q4-16 16-16z',
  );
  static final _purpleStar = _parseSvgPath(
    'M884 396q8 0 12 12l10 32q2 6 10 10l32 10q12 4 12 12t-12 12l-32 10q-8 4-10 10l-10 32q-4 12-12 12t-12-12l-10-32q-2-6-10-10l-32-10q-12-4-12-12t12-12l32-10q8-4 10-10l10-32q4-12 12-12z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1024.0, size.height / 1024.0);

    canvas.drawPath(_moon, Paint()..color = const Color(0xFFE9A629));
    canvas.drawPath(_blueStar, Paint()..color = const Color(0xFF526BD1));
    canvas.drawPath(_purpleStar, Paint()..color = const Color(0xFFA45AC2));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GreetingEveningSvgPainter oldDelegate) => false;
}

// ── Dropdown Menu Painters ────────────────────────────────────────────────────

class _MenuAddItemSvgPainter extends CustomPainter {
  const _MenuAddItemSvgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512.0, size.height / 512.0);

    canvas.drawCircle(
      const Offset(256, 256),
      256,
      Paint()..color = const Color(0xFF25B6D2),
    );
    final white = Paint()..color = Colors.white;
    canvas.drawRect(const Rect.fromLTWH(240, 120, 32, 272), white);
    canvas.drawRect(const Rect.fromLTWH(120, 240, 272, 32), white);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MenuAddItemSvgPainter oldDelegate) => false;
}

class _MenuGeneratePasswordSvgPainter extends CustomPainter {
  const _MenuGeneratePasswordSvgPainter();

  static final _shaftTop = _parseSvgPath(
    'M41.727,31.727c-0.923,1.863-2.099,3.578-3.487,5.098L62,60.586V52L41.727,31.727z',
  );
  static final _shaftBottom = _parseSvgPath(
    'M30.35,42.35L32,44h5c0.553,0,1,0.447,1,1v5h5c0.553,0,1,0.447,1,1v5h5c0.553,0,1,0.447,1,1v5h10.586L36.825,38.238C34.938,39.963,32.749,41.361,30.35,42.35z',
  );
  static final _darkOuterRing = _parseSvgPath(
    'M22,10c-6.617,0-12,5.383-12,12s5.383,12,12,12s12-5.383,12-12S28.617,10,22,10z M22,32c-5.514,0-10-4.486-10-10s4.486-10,10-10s10,4.486,10,10S27.514,32,22,32z',
  );
  static final _darkInnerRing = _parseSvgPath(
    'M22,14c-4.411,0-8,3.588-8,8c0,4.41,3.589,8,8,8s8-3.59,8-8C30,17.588,26.411,14,22,14z M22,28c-3.309,0-6-2.691-6-6s2.691-6,6-6s6,2.691,6,6S25.309,28,22,28z',
  );
  static final _darkOutline = _parseSvgPath(
    'M63.414,50.586l-20.83-20.83C43.497,27.342,44,24.729,44,22C44,9.869,34.131,0,22,0S0,9.869,0,22s9.869,22,22,22c2.195,0,4.315-0.328,6.318-0.93c0.076,0.121,0.162,0.238,0.268,0.344l2,2C30.961,45.789,31.47,46,32,46h4v4c0,1.104,0.896,2,2,2h4v4c0,1.104,0.896,2,2,2h4v4c0,1.104,0.896,2,2,2h12c1.104,0,2-0.896,2-2V52C64,51.469,63.789,50.961,63.414,50.586z M22,42C10.972,42,2,33.027,2,22C2,10.971,10.972,2,22,2s20,8.971,20,20C42,33.027,33.028,42,22,42z M50,62v-5c0-0.553-0.447-1-1-1h-5v-5c0-0.553-0.447-1-1-1h-5v-5c0-0.553-0.447-1-1-1h-5l-1.65-1.65c2.399-0.988,4.588-2.387,6.476-4.111L60.586,62H50z M62,60.586L38.239,36.824c1.389-1.52,2.564-3.234,3.487-5.098L62,52V60.586z',
  );
  static final _tealOuter = _parseSvgPath(
    'M22,2C10.972,2,2,10.971,2,22c0,11.027,8.972,20,20,20s20-8.973,20-20C42,10.971,33.028,2,22,2z M22,34c-6.627,0-12-5.373-12-12s5.373-12,12-12s12,5.373,12,12S28.627,34,22,34z',
  );
  static final _tealInner = _parseSvgPath(
    'M22,12c-5.522,0-10,4.477-10,10c0,5.521,4.478,10,10,10s10-4.479,10-10C32,16.477,27.522,12,22,12z M22,30c-4.418,0-8-3.582-8-8s3.582-8,8-8s8,3.582,8,8S26.418,30,22,30z',
  );
  static final _shaftShade = _parseSvgPath(
    'M62,52v8.586L38.239,36.824c1.389-1.52,2.564-3.234,3.487-5.098L62,52z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 64.0, size.height / 64.0);

    final sage = Paint()..color = const Color(0xFFB4CCB9);
    canvas.drawPath(_shaftTop, sage);
    canvas.drawPath(_shaftBottom, sage);

    final dark = Paint()..color = const Color(0xFF394240);
    canvas.drawPath(_darkOuterRing, dark);
    canvas.drawPath(_darkInnerRing, dark);
    canvas.drawPath(_darkOutline, dark);

    final teal = Paint()..color = const Color(0xFF45AAB8);
    canvas.drawPath(_tealOuter, teal);
    canvas.drawPath(_tealInner, teal);

    canvas.drawPath(
      _shaftShade,
      Paint()..color = Colors.black.withValues(alpha: 0.15),
    );
    canvas.drawPath(
      _tealInner,
      Paint()..color = Colors.black.withValues(alpha: 0.20),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MenuGeneratePasswordSvgPainter oldDelegate) =>
      false;
}

class _MenuSettingsSvgPainter extends CustomPainter {
  const _MenuSettingsSvgPainter();

  static final _gearFill = _parseSvgPath(
    'M19.74,14H22V10H19.74l0-.14a8.17,8.17,0,0,0-.82-1.92l1.6-1.6L17.66,3.51l-1.6,1.6A8,8,0,0,0,14,4.25V2H10V4.25a8,8,0,0,0-2.06.86l-1.6-1.6L3.51,6.34l1.6,1.6a8.17,8.17,0,0,0-.82,1.92l0,.14H2v4H4.26l0,.14a8.17,8.17,0,0,0,.82,1.92l-1.6,1.6,2.83,2.83,1.6-1.6a8,8,0,0,0,2.06.86V22h4V19.75a8,8,0,0,0,2.06-.86l1.6,1.6,2.83-2.83-1.6-1.6a8.17,8.17,0,0,0,.82-1.92ZM12,15a3,3,0,1,1,3-3A3,3,0,0,1,12,15Z',
  );
  static final _gearStroke = _parseSvgPath(
    'M19.74,14H22V10H19.74l0-.14a8.17,8.17,0,0,0-.82-1.92l1.6-1.6L17.66,3.51l-1.6,1.6A8,8,0,0,0,14,4.25V2H10V4.25a8,8,0,0,0-2.06.86l-1.6-1.6L3.51,6.34l1.6,1.6a8.17,8.17,0,0,0-.82,1.92l0,.14H2v4H4.26l0,.14a8.17,8.17,0,0,0,.82,1.92l-1.6,1.6,2.83,2.83,1.6-1.6a8,8,0,0,0,2.06.86V22h4V19.75a8,8,0,0,0,2.06-.86l1.6,1.6,2.83-2.83-1.6-1.6a8.17,8.17,0,0,0,.82-1.92Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    canvas.drawPath(
      _gearFill,
      Paint()..color = const Color(0xFF059CF7).withValues(alpha: 0.10),
    );
    final stroke = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.miter;
    canvas.drawCircle(const Offset(12, 12), 3, stroke);
    canvas.drawPath(_gearStroke, stroke);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MenuSettingsSvgPainter oldDelegate) => false;
}

class _MenuSwitchVaultSvgPainter extends CustomPainter {
  const _MenuSwitchVaultSvgPainter();

  static final _topKnob = _parseSvgPath(
    'M94,63.9c-36.3,0-65.8,29.5-65.8,65.8s29.5,65.8,65.8,65.8s65.8-29.5,65.8-65.8S130.2,63.9,94,63.9z',
  );
  static final _bottomKnob = _parseSvgPath(
    'M414,312.6c-36.3,0-65.8,29.5-65.8,65.8s29.5,65.8,65.8,65.8s65.8-29.5,65.8-65.8S450.3,312.6,414,312.6z',
  );
  static final _topFrame = _parseSvgPath(
    'M94,223.6h320c51.8,0,94-42.2,94-94s-42.2-94-94-94H94c-51.8,0-94,42.2-94,94S42.2,223.6,94,223.6z M161,63.9h253c36.3,0,65.8,29.5,65.8,65.8s-29.5,65.8-65.8,65.8H161c16.6-17,27-40.2,27-65.8S177.7,80.9,161,63.9z M94,63.9c36.3,0,65.8,29.5,65.8,65.8s-29.5,65.8-65.8,65.8S28.2,166,28.2,129.7S57.7,63.9,94,63.9z',
  );
  static final _topTrackBg = _parseSvgPath(
    'M414,63.9H161c16.6,17,27,40.2,27,65.8s-10.3,48.8-26.9,65.8h253c36.3,0,65.8-29.5,65.8-65.8c0-4.5-0.5-9-1.3-13.2C472.3,86.5,445.7,63.9,414,63.9z',
  );
  static final _topTrackFill = _parseSvgPath(
    'M414,167.2c20.7,0,37.5-16.8,37.5-37.5S434.7,92.1,414,92.1H180c5.1,11.5,7.9,24.2,7.9,37.6s-2.9,26-7.9,37.5H414z',
  );
  static final _bottomFrame = _parseSvgPath(
    'M414,284.4H94c-51.8,0-94,42.2-94,94s42.2,94,94,94h320c51.8,0,94-42.2,94-94S465.8,284.4,414,284.4z M94,444.1c-36.3,0-65.8-29.5-65.8-65.8s29.5-65.8,65.8-65.8h253c-16.6,17-27,40.2-27,65.8c0,25.6,10.3,48.8,27,65.8L94,444.1L94,444.1z M414,444.1c-36.3,0-65.8-29.5-65.8-65.8s29.5-65.8,65.8-65.8s65.8,29.5,65.8,65.8S450.3,444.1,414,444.1z',
  );
  static final _bottomTrackBg = _parseSvgPath(
    'M347,312.6H94c-36.3,0-65.8,29.5-65.8,65.8c0,4.5,0.5,9,1.3,13.2c6.1,29.9,32.7,52.5,64.4,52.5h253c-16.6-17-26.9-40.2-26.9-65.8C320,352.8,330.3,329.5,347,312.6z',
  );
  static final _bottomTrackFill = _parseSvgPath(
    'M94,415.9h233.9c-5-11.5-7.9-24.2-7.9-37.5c0-13.4,2.9-26,7.9-37.6H94c-20.7,0-37.5,16.8-37.5,37.5C56.4,399,73.3,415.9,94,415.9z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 508.0, size.height / 508.0);

    final blue = Paint()..color = const Color(0xFF56ACE0);
    final yellow = Paint()..color = const Color(0xFFFFC10D);
    final navy = Paint()..color = const Color(0xFF194F82);
    final white = Paint()..color = Colors.white;

    canvas.drawPath(_topKnob, blue);
    canvas.drawPath(_bottomKnob, yellow);
    canvas.drawPath(_topFrame, navy);
    canvas.drawPath(_topTrackBg, white);
    canvas.drawPath(_topTrackFill, yellow);
    canvas.drawPath(_bottomFrame, navy);
    canvas.drawPath(_bottomTrackBg, white);
    canvas.drawPath(_bottomTrackFill, blue);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MenuSwitchVaultSvgPainter oldDelegate) => false;
}

class _MenuLockVaultSvgPainter extends CustomPainter {
  const _MenuLockVaultSvgPainter();

  static final _shackle = _parseSvgPath(
    'M512 85.333333c-117.333333 0-213.333333 96-213.333333 213.333334v85.333333h85.333333v-85.333333c0-70.4 57.6-128 128-128s128 57.6 128 128v85.333333h85.333333v-85.333333c0-117.333333-96-213.333333-213.333333-213.333334z',
  );
  static final _body = _parseSvgPath(
    'M768 938.666667H256c-46.933333 0-85.333333-38.4-85.333333-85.333334V469.333333c0-46.933333 38.4-85.333333 85.333333-85.333333h512c46.933333 0 85.333333 38.4 85.333333 85.333333v384c0 46.933333-38.4 85.333333-85.333333 85.333334z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1024.0, size.height / 1024.0);

    canvas.drawPath(_shackle, Paint()..color = const Color(0xFF424242));
    canvas.drawPath(_body, Paint()..color = const Color(0xFFFB8C00));
    canvas.drawCircle(
      const Offset(512, 661.333333),
      64,
      Paint()..color = const Color(0xFFC76E00),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MenuLockVaultSvgPainter oldDelegate) => false;
}

class _VaultMenuSaveAsSvgPainter extends CustomPainter {
  const _VaultMenuSaveAsSvgPainter();

  static final _arrow = _parseSvgPath(
    'M16.71,11.29a1,1,0,0,0-1.42,0L13,13.59V3a1,1,0,0,0-2,0V13.59l-2.29-2.3a1,1,0,1,0-1.42,1.42l4,4a1,1,0,0,0,1.42,0l4-4A1,1,0,0,0,16.71,11.29Z',
  );
  static final _tray = _parseSvgPath(
    'M18.86,22H5.14A2.08,2.08,0,0,1,3,20V16a1,1,0,0,1,2,0v4s.06,0,.14,0H18.86A.22.22,0,0,0,19,20V16a1,1,0,0,1,2,0v4A2.08,2.08,0,0,1,18.86,22Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    canvas.drawPath(_arrow, Paint()..color = const Color(0xFF2CA9BC));
    canvas.drawPath(_tray, Paint()..color = Colors.black);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VaultMenuSaveAsSvgPainter oldDelegate) => false;
}

class _VaultMenuSetDefaultSvgPainter extends CustomPainter {
  const _VaultMenuSetDefaultSvgPainter();

  static final _star = _parseSvgPath(
    'M16.0005 0L21.4392 9.27275L32.0005 11.5439L24.8005 19.5459L25.889 30.2222L16.0005 25.895L6.11194 30.2222L7.20049 19.5459L0.000488281 11.5439L10.5618 9.27275L16.0005 0Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 32.0, size.height / 32.0);
    canvas.translate(0, 0.5);

    canvas.drawPath(_star, Paint()..color = const Color(0xFFFFCB45));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VaultMenuSetDefaultSvgPainter oldDelegate) =>
      false;
}

class _VaultMenuDuplicateSvgPainter extends CustomPainter {
  const _VaultMenuDuplicateSvgPainter();

  static final _backSheet = _parseSvgPath(
    'M789.8112 822.2208a30.72 30.72 0 0 1-6.9632-60.672 132.096 132.096 0 0 0 102.4-129.1776V272.5376A133.12 133.12 0 0 0 752.64 139.8272H392.6528a132.5056 132.5056 0 0 0-128.7168 100.1984A30.72 30.72 0 0 1 204.3392 225.28a193.9456 193.9456 0 0 1 188.3136-146.8928H752.64a194.56 194.56 0 0 1 194.2016 194.1504v359.8336a193.3824 193.3824 0 0 1-149.76 189.0304 30.2592 30.2592 0 0 1-7.2704 0.8192z',
  );
  static final _frontSheet = _parseSvgPath(
    'M602.9312 945.6128H299.9808a222.8224 222.8224 0 0 1-222.6176-222.5664V419.84a222.8736 222.8736 0 0 1 222.6176-222.4128h302.9504A222.8736 222.8736 0 0 1 825.5488 419.84v303.0016a222.8224 222.8224 0 0 1-222.6176 222.7712zM299.9808 258.8672A161.3312 161.3312 0 0 0 138.8032 419.84v303.0016a161.3312 161.3312 0 0 0 161.1776 161.1264h302.9504a161.3312 161.3312 0 0 0 161.1776-161.1264V419.84a161.3312 161.3312 0 0 0-161.1776-161.1776z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1024.0, size.height / 1024.0);

    canvas.drawPath(_backSheet, Paint()..color = const Color(0xFF7EC1FC));
    canvas.drawPath(_frontSheet, Paint()..color = const Color(0xFF555555));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VaultMenuDuplicateSvgPainter oldDelegate) =>
      false;
}

class _VaultMenuDeleteSvgPainter extends CustomPainter {
  const _VaultMenuDeleteSvgPainter();

  static final _barLeft = _parseSvgPath(
    'M180.066,413.377c-8.69,0-15.738-7.047-15.738-15.738V296.918c0-8.69,7.047-15.738,15.738-15.738s15.738,7.047,15.738,15.738v100.721C195.803,406.329,188.756,413.377,180.066,413.377z',
  );
  static final _barCenter = _parseSvgPath(
    'M256,413.377c-8.69,0-15.738-7.047-15.738-15.738V296.918c0-8.69,7.047-15.738,15.738-15.738c8.69,0,15.738,7.047,15.738,15.738v100.721C271.738,406.329,264.69,413.377,256,413.377z',
  );
  static final _barRight = _parseSvgPath(
    'M331.934,413.377c-8.69,0-15.738-7.047-15.738-15.738V296.918c0-8.69,7.047-15.738,15.738-15.738s15.738,7.047,15.738,15.738v100.721C347.672,406.329,340.625,413.377,331.934,413.377z',
  );
  static final _outline = _parseSvgPath(
    'M395.935,73.706c-8.69,0-15.738,7.047-15.738,15.738s7.047,15.738,15.738,15.738c18.295,0,33.18,14.885,33.18,33.18v37.64H407.08H104.92H82.886v-37.64c0-18.295,14.885-33.18,33.18-33.18h163.541c8.69,0,15.738-7.047,15.738-15.738s-7.047-15.738-15.738-15.738h-92.852v-42.23h138.492v57.968c0,8.69,7.047,15.738,15.738,15.738s15.738-7.047,15.738-15.738V15.738c0-8.69-7.047-15.738-15.738-15.738H171.017c-8.69,0-15.738,7.047-15.738,15.738v57.968h-39.214c-35.651,0-64.655,29.005-64.655,64.655v53.377c0,8.69,7.047,15.738,15.738,15.738h22.034v288.786c0,8.69,7.047,15.738,15.738,15.738h302.16c8.69,0,15.738-7.047,15.738-15.738V207.476h22.034c8.69,0,15.738-7.047,15.738-15.738v-53.377C460.59,102.71,431.585,73.706,395.935,73.706z M391.342,480.525H120.658V207.476h270.685V480.525z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 512.0, size.height / 512.0);

    canvas.drawRect(
      const Rect.fromLTWH(104.923, 191.732, 302.163, 304.524),
      Paint()..color = const Color(0xFFF4B2B0),
    );
    final crimson = Paint()..color = const Color(0xFFB3404A);
    canvas.drawPath(_barLeft, crimson);
    canvas.drawPath(_barCenter, crimson);
    canvas.drawPath(_barRight, crimson);
    canvas.drawPath(_outline, crimson);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _VaultMenuDeleteSvgPainter oldDelegate) => false;
}

class _ItemEditSvgPainter extends CustomPainter {
  const _ItemEditSvgPainter();

  static final _frame = _parseSvgPath(
    'M823.3 938.8H229.4c-71.6 0-129.8-58.2-129.8-129.8V215.1c0-71.6 58.2-129.8 129.8-129.8h297c23.6 0 42.7 19.1 42.7 42.7s-19.1 42.7-42.7 42.7h-297c-24.5 0-44.4 19.9-44.4 44.4V809c0 24.5 19.9 44.4 44.4 44.4h593.9c24.5 0 44.4-19.9 44.4-44.4V512c0-23.6 19.1-42.7 42.7-42.7s42.7 19.1 42.7 42.7v297c0 71.6-58.2 129.8-129.8 129.8z',
  );
  static final _pen = _parseSvgPath(
    'M483 756.5c-1.8 0-3.5-0.1-5.3-0.3l-134.5-16.8c-19.4-2.4-34.6-17.7-37-37l-16.8-134.5c-1.6-13.1 2.9-26.2 12.2-35.5l374.6-374.6c51.1-51.1 134.2-51.1 185.3 0l26.3 26.3c24.8 24.7 38.4 57.6 38.4 92.7 0 35-13.6 67.9-38.4 92.7L513.2 744c-8.1 8.1-19 12.5-30.2 12.5z m-96.3-97.7l80.8 10.1 359.8-359.8c8.6-8.6 13.4-20.1 13.4-32.3 0-12.2-4.8-23.7-13.4-32.3L801 218.2c-17.9-17.8-46.8-17.8-64.6 0L376.6 578l10.1 80.8z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1024.0, size.height / 1024.0);

    canvas.drawPath(_frame, Paint()..color = const Color(0xFF3688FF));
    canvas.drawPath(_pen, Paint()..color = const Color(0xFF5F6379));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ItemEditSvgPainter oldDelegate) => false;
}

// ── Minimal SVG Path Parser ───────────────────────────────────────────────────

Path _polygonPath(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (var i = 1; i < points.length; i++) {
    path.lineTo(points[i].dx, points[i].dy);
  }
  return path..close();
}

Path _parseSvgPath(String d) {
  final path = Path();
  final len = d.length;
  var i = 0;

  void skipSeparators() {
    while (i < len) {
      final ch = d.codeUnitAt(i);
      if (ch == 32 || ch == 9 || ch == 10 || ch == 13 || ch == 44) {
        i++;
      } else {
        break;
      }
    }
  }

  bool isCommand(int code) =>
      (code >= 65 && code <= 90) || (code >= 97 && code <= 122);

  double readNumber() {
    skipSeparators();
    final start = i;
    if (i < len && (d[i] == '+' || d[i] == '-')) i++;
    var hasDot = false;
    while (i < len) {
      final c = d.codeUnitAt(i);
      if (c >= 48 && c <= 57) {
        i++;
      } else if (c == 46 && !hasDot) {
        hasDot = true;
        i++;
      } else {
        break;
      }
    }
    if (i < len && (d[i] == 'e' || d[i] == 'E')) {
      i++;
      if (i < len && (d[i] == '+' || d[i] == '-')) i++;
      while (i < len) {
        final c = d.codeUnitAt(i);
        if (c >= 48 && c <= 57) {
          i++;
        } else {
          break;
        }
      }
    }
    return double.parse(d.substring(start, i));
  }

  bool readFlag() {
    skipSeparators();
    final flag = d[i] == '1';
    i++;
    return flag;
  }

  double cx = 0, cy = 0;
  double sx = 0, sy = 0;
  double lastCx = 0, lastCy = 0;
  var prevCmd = '';
  var cmd = '';

  while (true) {
    skipSeparators();
    if (i >= len) break;
    if (isCommand(d.codeUnitAt(i))) {
      cmd = d[i++];
    } else if (cmd == 'M') {
      cmd = 'L';
    } else if (cmd == 'm') {
      cmd = 'l';
    }

    switch (cmd) {
      case 'M':
        cx = readNumber();
        cy = readNumber();
        sx = cx;
        sy = cy;
        path.moveTo(cx, cy);
      case 'm':
        cx += readNumber();
        cy += readNumber();
        sx = cx;
        sy = cy;
        path.moveTo(cx, cy);
      case 'L':
        cx = readNumber();
        cy = readNumber();
        path.lineTo(cx, cy);
      case 'l':
        cx += readNumber();
        cy += readNumber();
        path.lineTo(cx, cy);
      case 'H':
        cx = readNumber();
        path.lineTo(cx, cy);
      case 'h':
        cx += readNumber();
        path.lineTo(cx, cy);
      case 'V':
        cy = readNumber();
        path.lineTo(cx, cy);
      case 'v':
        cy += readNumber();
        path.lineTo(cx, cy);
      case 'C':
        final x1 = readNumber();
        final y1 = readNumber();
        final x2 = readNumber();
        final y2 = readNumber();
        final x = readNumber();
        final y = readNumber();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastCx = x2;
        lastCy = y2;
        cx = x;
        cy = y;
      case 'c':
        final x1 = cx + readNumber();
        final y1 = cy + readNumber();
        final x2 = cx + readNumber();
        final y2 = cy + readNumber();
        final x = cx + readNumber();
        final y = cy + readNumber();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastCx = x2;
        lastCy = y2;
        cx = x;
        cy = y;
      case 'S':
        final isCubic =
            prevCmd == 'C' || prevCmd == 'c' || prevCmd == 'S' || prevCmd == 's';
        final x1 = isCubic ? 2 * cx - lastCx : cx;
        final y1 = isCubic ? 2 * cy - lastCy : cy;
        final x2 = readNumber();
        final y2 = readNumber();
        final x = readNumber();
        final y = readNumber();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastCx = x2;
        lastCy = y2;
        cx = x;
        cy = y;
      case 's':
        final isCubic =
            prevCmd == 'C' || prevCmd == 'c' || prevCmd == 'S' || prevCmd == 's';
        final x1 = isCubic ? 2 * cx - lastCx : cx;
        final y1 = isCubic ? 2 * cy - lastCy : cy;
        final x2 = cx + readNumber();
        final y2 = cy + readNumber();
        final x = cx + readNumber();
        final y = cy + readNumber();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastCx = x2;
        lastCy = y2;
        cx = x;
        cy = y;
      case 'Q':
        final x1 = readNumber();
        final y1 = readNumber();
        final x = readNumber();
        final y = readNumber();
        path.quadraticBezierTo(x1, y1, x, y);
        lastCx = x1;
        lastCy = y1;
        cx = x;
        cy = y;
      case 'q':
        final x1 = cx + readNumber();
        final y1 = cy + readNumber();
        final x = cx + readNumber();
        final y = cy + readNumber();
        path.quadraticBezierTo(x1, y1, x, y);
        lastCx = x1;
        lastCy = y1;
        cx = x;
        cy = y;
      case 'T':
        final isQuad =
            prevCmd == 'Q' || prevCmd == 'q' || prevCmd == 'T' || prevCmd == 't';
        final x1 = isQuad ? 2 * cx - lastCx : cx;
        final y1 = isQuad ? 2 * cy - lastCy : cy;
        final x = readNumber();
        final y = readNumber();
        path.quadraticBezierTo(x1, y1, x, y);
        lastCx = x1;
        lastCy = y1;
        cx = x;
        cy = y;
      case 't':
        final isQuad =
            prevCmd == 'Q' || prevCmd == 'q' || prevCmd == 'T' || prevCmd == 't';
        final x1 = isQuad ? 2 * cx - lastCx : cx;
        final y1 = isQuad ? 2 * cy - lastCy : cy;
        final x = cx + readNumber();
        final y = cy + readNumber();
        path.quadraticBezierTo(x1, y1, x, y);
        lastCx = x1;
        lastCy = y1;
        cx = x;
        cy = y;
      case 'A':
        final rx = readNumber();
        final ry = readNumber();
        final rotation = readNumber();
        final largeArc = readFlag();
        final sweep = readFlag();
        final x = readNumber();
        final y = readNumber();
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: rotation,
          largeArc: largeArc,
          clockwise: sweep,
        );
        cx = x;
        cy = y;
      case 'a':
        final rx = readNumber();
        final ry = readNumber();
        final rotation = readNumber();
        final largeArc = readFlag();
        final sweep = readFlag();
        final x = cx + readNumber();
        final y = cy + readNumber();
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: rotation,
          largeArc: largeArc,
          clockwise: sweep,
        );
        cx = x;
        cy = y;
      case 'Z':
      case 'z':
        path.close();
        cx = sx;
        cy = sy;
      default:
        break;
    }
    prevCmd = cmd;
  }

  return path;
}
