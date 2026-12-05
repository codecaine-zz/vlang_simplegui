module main

import os
import simplegui
import time

fn make_nested_container_spec() simplegui.FormSpec {
	return simplegui.FormSpec{
		title:            'Nested Container Studio'
		width:            960
		height:           680
		background_color: '#0f172a'
		font_color:       '#f8fafc'
		padding:          16
		spacing:          10
		controls:         [
			simplegui.ControlSpec{
				id:          'grp_account'
				layout_mode: 'group_box'
				text:        'Account Details'
				expand_fill: true
			},
			simplegui.ControlSpec{
				id:          'row_names'
				parent_id:   'grp_account'
				layout_mode: 'row'
			},
			simplegui.ControlSpec{
				id:           'inp_first'
				parent_id:    'row_names'
				control_type: 'input'
				text:         'Ada'
				min_width:    180
				max_width:    320
				width:        120 // should clamp up to min_width 180
				expand_fill:  true
			},
			simplegui.ControlSpec{
				id:           'inp_last'
				parent_id:    'row_names'
				control_type: 'input'
				text:         'Lovelace'
				min_width:    150
				max_width:    260
				width:        400 // should clamp down to max_width 260
			},
			simplegui.ControlSpec{
				id:          'grid_prefs'
				parent_id:   'grp_account'
				layout_mode: 'grid'
				grid_cols:   3
			},
			simplegui.ControlSpec{
				id:           'chk_alerts'
				parent_id:    'grid_prefs'
				control_type: 'checkbox'
				text:         'Alerts'
				checked:      true
			},
			simplegui.ControlSpec{
				id:           'chk_sync'
				parent_id:    'grid_prefs'
				control_type: 'checkbox'
				text:         'Auto Sync'
				checked:      false
			},
			simplegui.ControlSpec{
				id:           'chk_audit'
				parent_id:    'grid_prefs'
				control_type: 'checkbox'
				text:         'Audit Log'
				checked:      true
			},
			simplegui.ControlSpec{
				id:          'flex_actions'
				layout_mode: 'flex_box'
				placeholder: 'row|space_between|center'
			},
			simplegui.ControlSpec{
				id:           'btn_cancel'
				parent_id:    'flex_actions'
				control_type: 'button'
				text:         'Cancel'
			},
			simplegui.ControlSpec{
				id:           'btn_save'
				parent_id:    'flex_actions'
				control_type: 'button'
				text:         'Save Profile'
				expand_fill:  true
			}.with_event('onClick', 'on_btn_save_click'),
		]
	}
}

fn test_nested_container_v_codegen_and_expand_fill() {
	spec := make_nested_container_spec()
	code := simplegui.generate_v_code(spec)

	assert code.contains("win.begin_group_box('grp_account', 'Account Details')")
	assert code.contains("win.begin_row('row_names')")
	assert code.contains("win.add_input('inp_first', 'Ada')")
	assert code.contains('.expand_fill()')
	assert code.contains("win.set_control_width('inp_first', 180)")
	assert code.contains("win.set_control_width('inp_last', 260)")
	assert code.contains('win.end_row()')
	assert code.contains("win.begin_grid('grid_prefs', 3, 10)")
	assert code.contains("win.add_checkbox('chk_alerts', 'Alerts', true)")
	assert code.contains('win.end_grid()')
	assert code.contains('win.end_group_box()')
	assert code.contains("win.begin_flex_box('flex_actions', 'row', 'space_between', 'center')")
	assert code.contains("win.add_button('btn_save', 'Save Profile')")
	assert code.contains('win.end_flex_box()')
	assert code.contains("win.on_click('btn_save', on_btn_save_click)")
	assert code.contains('fn on_btn_save_click(mut win simplegui.SimpleWindow)')

	// Verify nesting order: group_box opens before row_names, and row_names closes before grid_prefs opens
	idx_grp_open := code.index("win.begin_group_box('grp_account'") or { -1 }
	idx_row_open := code.index("win.begin_row('row_names')") or { -1 }
	idx_row_close := code.index('win.end_row()') or { -1 }
	idx_grid_open := code.index("win.begin_grid('grid_prefs', 3, 10)") or { -1 }
	idx_grp_close := code.index('win.end_group_box()') or { -1 }
	assert idx_grp_open >= 0
	assert idx_grp_open < idx_row_open
	assert idx_row_open < idx_row_close
	assert idx_row_close < idx_grid_open
	assert idx_grid_open < idx_grp_close
}

fn test_additional_container_modes_tabs_split_view_collapsible() {
	spec := simplegui.FormSpec{
		title:    'Workspace Containers'
		width:    900
		height:   600
		controls: [
			simplegui.ControlSpec{
				id:          'tabs_main'
				layout_mode: 'tabs'
				text:        'General,Security'
			},
			simplegui.ControlSpec{
				id:           'lbl_tab'
				parent_id:    'tabs_main'
				control_type: 'label'
				text:         'Tab Content'
			},
			simplegui.ControlSpec{
				id:          'split_main'
				layout_mode: 'split_view'
			},
			simplegui.ControlSpec{
				id:           'lbl_left'
				parent_id:    'split_main'
				control_type: 'label'
				text:         'Left Pane'
			},
			simplegui.ControlSpec{
				id:           'lbl_right'
				parent_id:    'split_main'
				control_type: 'label'
				text:         'Right Pane'
			},
			simplegui.ControlSpec{
				id:          'sec_adv'
				layout_mode: 'collapsible'
				text:        'Advanced Options'
			},
			simplegui.ControlSpec{
				id:           'chk_debug'
				parent_id:    'sec_adv'
				control_type: 'checkbox'
				text:         'Debug Mode'
			},
		]
	}

	code := simplegui.generate_v_code(spec)
	assert code.contains("win.begin_tab_container('tabs_main', ['General', 'Security'])")
	assert code.contains('win.end_tab_container()')
	assert code.contains("win.begin_split_view('split_main', true)")
	assert code.contains('win.split_view_next_pane()')
	assert code.contains('win.end_split_view()')
	assert code.contains("win.add_collapsible_section('sec_adv', 'Advanced Options', true)")

	mut win := simplegui.SimpleWindow{}
	win.load_form_spec(spec)
	assert win.has_control('tabs_main')
	assert win.has_control('lbl_tab')
	assert win.has_control('lbl_left')
	assert win.has_control('lbl_right')
	assert win.has_control('sec_adv')
	assert win.has_control('chk_debug')
}

fn test_load_form_spec_hierarchy_and_flat_backward_compat() {
	// Container hierarchy runtime load
	nested := make_nested_container_spec()
	mut nested_win := simplegui.SimpleWindow{}
	nested_win.load_form_spec(nested)
	assert nested_win.has_control('grp_account')
	assert nested_win.has_control('inp_first')
	assert nested_win.has_control('inp_last')
	assert nested_win.has_control('chk_alerts')
	assert nested_win.has_control('btn_save')
	assert nested_win.get_control_expand_fill('inp_first') == true
	assert nested_win.get_control_expand_fill('btn_save') == true
	assert nested_win.get_control_expand_fill('btn_cancel') == false

	// Flat spec backward compatibility
	flat := simplegui.get_default_form_spec()
	flat_code := simplegui.generate_v_code(flat)
	assert flat_code.contains("win.add_heading('📦 Profile Information')")
	assert flat_code.contains("win.add_input('input_fullname', 'Ada Lovelace')")
	assert !flat_code.contains('begin_group_box')
	assert !flat_code.contains('begin_grid')

	mut flat_win := simplegui.SimpleWindow{}
	flat_win.load_form_spec(flat)
	assert flat_win.has_control('input_fullname')
	assert flat_win.has_control('btn_submit')
}

fn test_json_roundtrip_with_container_fields_and_legacy_json() {
	spec := make_nested_container_spec()
	js := spec.to_json()
	decoded := simplegui.form_spec_from_json(js)

	assert decoded.title == spec.title
	assert decoded.width == spec.width
	assert decoded.height == spec.height
	assert decoded.controls.len == spec.controls.len

	assert decoded.controls[0].id == 'grp_account'
	assert decoded.controls[0].layout_mode == 'group_box'
	assert decoded.controls[0].expand_fill == true

	assert decoded.controls[2].id == 'inp_first'
	assert decoded.controls[2].parent_id == 'row_names'
	assert decoded.controls[2].min_width == 180
	assert decoded.controls[2].max_width == 320
	assert decoded.controls[2].expand_fill == true

	assert decoded.controls[4].id == 'grid_prefs'
	assert decoded.controls[4].layout_mode == 'grid'
	assert decoded.controls[4].grid_cols == 3

	assert decoded.controls[10].event_handlers['onClick'] == 'on_btn_save_click'

	// Legacy JSON without new v2 fields must decode cleanly with safe defaults
	legacy_json := '{"title":"Legacy Form","width":640,"height":480,"background_color":"#0f172a","font_color":"#ffffff","padding":12,"spacing":8,"controls":[{"id":"btn_ok","control_type":"button","x":20,"y":20,"width":120,"height":36,"text":"OK"}]}'
	legacy := simplegui.form_spec_from_json(legacy_json)
	assert legacy.title == 'Legacy Form'
	assert legacy.controls.len == 1
	assert legacy.controls[0].id == 'btn_ok'
	assert legacy.controls[0].parent_id == ''
	assert legacy.controls[0].layout_mode == ''
	assert legacy.controls[0].grid_cols == 0
	assert legacy.controls[0].expand_fill == false
}

fn test_split_codegen_and_nondestructive_save_load_roundtrip_project() {
	spec := make_nested_container_spec()
	split := simplegui.generate_split_v_code(spec)

	assert split.ui_code.contains('fn build_form_window() &simplegui.SimpleWindow')
	assert split.ui_code.contains("win.on_click('btn_save', on_btn_save_click)")
	assert !split.ui_code.contains('fn on_btn_save_click(')
	assert split.events_code.contains('fn on_btn_save_click(mut win simplegui.SimpleWindow)')
	assert split.events_code.contains('import simplegui')
	assert split.spec_json.contains('"layout_mode":"group_box"')

	// Also verify split codegen without handlers omits unused `import simplegui` in events_code
	no_ev_spec := simplegui.FormSpec{
		title:    'No Events'
		width:    400
		height:   300
		controls: [
			simplegui.ControlSpec{
				id:           'lbl_only'
				control_type: 'label'
				text:         'Static'
			},
		]
	}
	no_ev_split := simplegui.generate_split_v_code(no_ev_spec)
	assert !no_ev_split.events_code.contains('import simplegui')

	test_dir := os.join_path(os.temp_dir(), 'simplegui_designer_v2_test_${time.now().unix_milli()}')
	defer {
		os.rmdir_all(test_dir) or {}
	}

	// Initial save writes all 3 files
	simplegui.save_roundtrip_project(spec, test_dir, true) or { assert false, err.msg() }
	ui_path := os.join_path(test_dir, 'form_ui.v')
	events_path := os.join_path(test_dir, 'form_events.v')
	spec_path := os.join_path(test_dir, 'form_spec.json')

	assert os.exists(ui_path)
	assert os.exists(events_path)
	assert os.exists(spec_path)

	// Customize form_events.v as a developer would
	custom_events := "module main\n\nimport simplegui\n\n// CUSTOM USER LOGIC DO NOT OVERWRITE\nfn on_btn_save_click(mut win simplegui.SimpleWindow) {\n\twin.set_status('Custom saved!')\n}\n"
	os.write_file(events_path, custom_events) or { assert false, err.msg() }

	// Modify UI spec and re-save with preserve_events = true
	mut updated_spec := spec
	updated_spec.title = 'Updated Nested Studio'
	updated_spec.controls << simplegui.ControlSpec{
		id:           'btn_extra'
		parent_id:    'flex_actions'
		control_type: 'button'
		text:         'Extra'
	}.with_event('onClick', 'on_extra_click')

	simplegui.save_roundtrip_project(updated_spec, test_dir, true) or {
		assert false, err.msg()
	}

	// form_ui.v and form_spec.json are updated, while form_events.v is preserved!
	ui_after := os.read_file(ui_path) or { '' }
	events_after := os.read_file(events_path) or { '' }
	assert ui_after.contains('Updated Nested Studio')
	assert ui_after.contains("win.add_button('btn_extra', 'Extra')")
	assert events_after == custom_events

	// Round-trip load restores updated spec and hierarchy
	loaded := simplegui.load_roundtrip_project(test_dir) or {
		assert false, err.msg()
		simplegui.FormSpec{}
	}
	assert loaded.title == 'Updated Nested Studio'
	assert loaded.controls.len == spec.controls.len + 1
	assert loaded.controls.last().id == 'btn_extra'
	assert loaded.controls.last().parent_id == 'flex_actions'

	// Re-save with preserve_events = false overwrites form_events.v
	simplegui.save_roundtrip_project(updated_spec, test_dir, false) or {
		assert false, err.msg()
	}
	events_overwritten := os.read_file(events_path) or { '' }
	assert events_overwritten != custom_events
	assert events_overwritten.contains('fn on_extra_click(mut win simplegui.SimpleWindow)')
}
