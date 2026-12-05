module main

import simplegui

fn test_enable_devtools_registers_shortcut_and_command() {
	mut win := simplegui.SimpleWindow{}
	win.add_label('lbl_status', 'hello')
	ret := win.enable_devtools()
	assert ret == win

	cmds := win.list_commands()
	mut found_cmd := false
	for cmd in cmds {
		if cmd.id == 'devtools.inspect' {
			found_cmd = true
			assert simplegui.normalize_key_shortcut(cmd.shortcut) == 'cmd+opt+i'
		}
	}
	assert found_cmd == true

	// Verify Cmd+Opt+I key event is handled without blocking when headless
	handled := win.dispatch_event('window', 'key', 'cmd+opt+i')
	assert handled == true
}

fn test_inspect_control_info_captures_all_properties() {
	mut win := simplegui.SimpleWindow{}
	win.add_input('username', 'Ada')
	win.set_control_width('username', 240)
	win.set_control_height('username', 30)
	win.set_control_alignment('username', 'center')
	win.set_control_expand_fill('username', true)
	win.set_control_background_color('username', '#101828')
	win.set_control_font_color('username', '#f8fafc')
	win.set_control_font_size('username', 14)
	win.set_error('username', 'Must be unique')
	win.set_control_visible('username', false)
	win.set_control_enabled('username', false)

	// Modify value so dirty status flips to true
	win.set_text('username', 'Grace')

	info := win.inspect_control_info('username')
	assert info.found == true
	assert info.name == 'username'
	assert info.kind == 'input'
	assert info.value == 'Grace'
	assert info.visible == false
	assert info.enabled == false
	assert info.width == 240
	assert info.height == 30
	assert info.alignment == 'center'
	assert info.expand_fill == true
	assert info.error_text == 'Must be unique'
	assert info.dirty == true
	assert info.background_color == '#101828'
	assert info.font_color == '#f8fafc'
	assert info.font_size == 14

	// Missing control returns found == false
	missing := win.inspect_control_info('does_not_exist')
	assert missing.found == false
}

fn test_collect_devtools_snapshot_state_theme_and_wcag() {
	mut win := simplegui.new_simple_window('Snapshot Window', 640, 480)
	win.set_theme('Tokyo Night')
	win.add_input('host_label', 'demo-node')
	win.add_switch('telemetry', 'Telemetry', true)
	win.add_slider('workers', 6)
	win.set_text('host_label', 'demo-node-2')

	win.set_state('z_key', 'last')
	win.set_state('a_key', 'first')
	win.set_state('env', 'demo')

	snap := win.collect_devtools_snapshot()
	assert snap.window_title == 'Snapshot Window'
	assert snap.theme_name == 'Tokyo Night'
	assert snap.controls.len == 3
	assert snap.dirty_count == 1
	assert snap.state_keys == ['a_key', 'env', 'z_key']
	assert snap.state_values['env'] == 'demo'
	assert snap.contrast_total == 6
	assert snap.contrast_items.len == 6
	assert snap.aa_passed > 0
	assert snap.contrast_summary.contains('AA')
	assert snap.contrast_summary.contains('AAA')
}

fn test_filter_and_box_model_helpers() {
	controls := [
		simplegui.ControlDebugSnapshot{
			name:             'btn_save'
			kind:             'button'
			label:            'Save Profile'
			found:            true
			visible:          true
			enabled:          true
			width:            120
			height:           32
			alignment:        'right'
			background_color: '#1e293b'
			font_color:       '#ffffff'
		},
		simplegui.ControlDebugSnapshot{
			name:       'email_input'
			kind:       'input'
			value:      'ada@example.org'
			error_text: 'Invalid domain'
			found:      true
			visible:    true
			enabled:    true
		},
	]

	assert simplegui.filter_devtools_controls(controls, '').len == 2
	by_name := simplegui.filter_devtools_controls(controls, 'save')
	assert by_name.len == 1
	assert by_name[0].name == 'btn_save'

	by_err := simplegui.filter_devtools_controls(controls, 'domain')
	assert by_err.len == 1
	assert by_err[0].name == 'email_input'

	box_txt := simplegui.format_control_box_model(controls[0], 14, 8)
	assert box_txt.contains('padding: 14px')
	assert box_txt.contains('spacing: 8px')
	assert box_txt.contains('120px x 32px')
	assert box_txt.contains('Align: right')
	assert box_txt.contains('#1e293b')
}

fn test_build_devtools_window_populates_inspector_controls() {
	mut target := simplegui.new_simple_window('Demo App', 500, 400)
	target.set_theme('Apple Dark')
	target.add_input('app_name', 'Atlas')
	target.add_button('btn_run', 'Run')
	target.set_state('mode', 'demo')

	dw := simplegui.build_devtools_window(target)
	assert dw.has_control('devtools_search_input') == true
	assert dw.has_control('devtools_controls_list') == true
	assert dw.has_control('devtools_highlight_toggle') == true
	assert dw.has_control('devtools_box_model_view') == true
	assert dw.has_control('devtools_props_table') == true
	assert dw.has_control('devtools_state_table') == true
	assert dw.has_control('devtools_state_key_input') == true
	assert dw.has_control('devtools_state_val_input') == true
	assert dw.has_control('devtools_state_set_btn') == true
	assert dw.has_control('devtools_wcag_table') == true
	assert dw.has_control('devtools_wcag_summary_badge') == true

	// Verify state_store editor updates target window state
	dw.set_text('devtools_state_key_input', 'new_flag')
	dw.set_text('devtools_state_val_input', 'active')
	assert dw.dispatch_event('devtools_state_set_btn', 'click', '') == true
	assert target.get_state('new_flag') == 'active'
}
