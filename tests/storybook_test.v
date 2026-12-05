module main

import os
import simplegui

fn test_previewer_wires_all_themes() {
	repo_root := os.dir(os.dir(@FILE))
	previewer_path := os.join_path(repo_root, 'tools', 'vlang_simple_gui_previewer.v')
	assert os.exists(previewer_path), 'tools/vlang_simple_gui_previewer.v must exist'

	src := os.read_file(previewer_path) or { panic(err) }
	assert src.contains('simplegui.list_themes()'), 'previewer must populate theme_picker via simplegui.list_themes()'
	assert !src.contains("['Dracula', 'Nord', 'Dark', 'Light']"), 'previewer must not hardcode the 4-theme array'

	themes := simplegui.list_themes()
	assert themes.len >= 50, 'expected at least 50 themes from simplegui.list_themes(), got ${themes.len}'
}

fn test_component_storybook_compiles_and_catalog_logic_passes() {
	repo_root := os.dir(os.dir(@FILE))
	storybook_src := os.join_path(repo_root, 'tools', 'component_storybook.v')
	assert os.exists(storybook_src), 'tools/component_storybook.v must exist'

	vexe := os.getenv_opt('VEXE') or { @VEXE }
	tmp_bin := os.join_path(os.temp_dir(), 'test_component_storybook_bin')
	defer {
		os.rm(tmp_bin) or {}
	}

	build_res := os.execute('${os.quoted_path(vexe)} -o ${os.quoted_path(tmp_bin)} ${os.quoted_path(storybook_src)}')
	assert build_res.exit_code == 0, 'component_storybook.v failed to compile:\n${build_res.output}'

	verify_res := os.execute('${os.quoted_path(tmp_bin)} --verify-catalog')
	assert verify_res.exit_code == 0, 'component_storybook --verify-catalog failed:\n${verify_res.output}'
	assert verify_res.output.contains('STORYBOOK_CATALOG_VERIFY_OK')
}

fn test_previewer_compiles_cleanly() {
	repo_root := os.dir(os.dir(@FILE))
	previewer_src := os.join_path(repo_root, 'tools', 'vlang_simple_gui_previewer.v')
	assert os.exists(previewer_src), 'tools/vlang_simple_gui_previewer.v must exist'

	vexe := os.getenv_opt('VEXE') or { @VEXE }
	tmp_bin := os.join_path(os.temp_dir(), 'test_previewer_bin')
	defer {
		os.rm(tmp_bin) or {}
	}

	build_res := os.execute('${os.quoted_path(vexe)} -o ${os.quoted_path(tmp_bin)} ${os.quoted_path(previewer_src)}')
	assert build_res.exit_code == 0, 'vlang_simple_gui_previewer.v failed to compile:\n${build_res.output}'
}
