from kittens.tui.handler import result_handler
from kitty.layout.splits import Pair, Splits


def main(args):
    pass


def axis_units(child, horizontal):
    if child is None:
        return 0
    if isinstance(child, Pair) and child.horizontal == horizontal:
        return axis_units(child.one, horizontal) + axis_units(child.two, horizontal)
    return 1


@result_handler(no_ui=True)
def handle_result(args, answer, target_window_id, boss):
    window = boss.window_id_map.get(target_window_id)
    tab = window.tabref() if window is not None else None
    if tab is None or not isinstance(tab.current_layout, Splits):
        return

    layout = tab.current_layout
    # The built-in equalize action is available in Kitty 0.47.2 and later.
    if layout.layout_action('equalize', (), tab.windows) is None:
        for pair in layout.pairs_root.self_and_descendants():
            first = axis_units(pair.one, pair.horizontal)
            second = axis_units(pair.two, pair.horizontal)
            if first and second:
                pair.bias = first / (first + second)

    tab.relayout()
