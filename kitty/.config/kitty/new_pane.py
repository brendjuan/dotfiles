from kittens.tui.handler import result_handler


def main(args):
    pass


@result_handler(no_ui=True)
def handle_result(args, answer, target_window_id, boss):
    tab = boss.active_tab
    args = ["--cwd=current"]
    if tab is not None and len(tab) == 1:
        args.insert(0, "--location=vsplit")
    boss.launch(*args)
