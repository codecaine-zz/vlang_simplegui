module main

import simplegui
import os

struct DesignerState {
pub mut:
	spec simplegui.FormSpec
}

fn action_copy_v_code(mut w simplegui.SimpleWindow, state &DesignerState) {
	code := simplegui.generate_v_code(state.spec)
	w.copy_to_clipboard(code)
	w.alert('V Source Code Exported',
		'Generated V source code with Delphi/VB style placeholders copied to clipboard.\n\nYou can paste it into any .v file and run it.')
	w.toast('V source code copied')
}

fn action_copy_split_ui(mut w simplegui.SimpleWindow, state &DesignerState) {
	split := simplegui.generate_split_v_code(state.spec)
	w.copy_to_clipboard(split.ui_code)
	w.alert('Split UI Code Exported',
		'Generated split form_ui.v source code copied to clipboard.\n\nUse "Save Project" to export form_ui.v, form_events.v, and form_spec.json together.')
	w.toast('Split UI code copied')
}

fn action_copy_html(mut w simplegui.SimpleWindow, state &DesignerState) {
	html_code := simplegui.generate_html_code(state.spec)
	w.copy_to_clipboard(html_code)
	w.alert('HTML/CSS Webpage Code Exported',
		'Generated standalone HTML5 & CSS webpage code copied to clipboard.\n\nYou can save it as an .html file or open it in any web browser.')
	w.toast('HTML/CSS webpage code copied')
}

fn action_save_project(mut w simplegui.SimpleWindow, state &DesignerState) {
	dir := w.select_folder()
	if dir == '' {
		return
	}
	simplegui.save_roundtrip_project(state.spec, dir, true) or {
		w.alert('Save Project Failed', err.msg())
		return
	}
	w.toast('Round-trip project saved')
	w.set_status('Saved form_ui.v and form_spec.json (preserved existing form_events.v).')
}

fn action_open_project(mut w simplegui.SimpleWindow, mut state DesignerState) {
	dir := w.select_folder()
	if dir == '' {
		return
	}
	loaded := simplegui.load_roundtrip_project(dir) or {
		w.alert('Open Project Failed', err.msg())
		return
	}
	state.spec = loaded
	w.set_html('designer_canvas', simplegui.compile_designer_html(state.spec))
	w.toast('Loaded project: ${state.spec.title}')
	w.set_status('Opened project: ${state.spec.title}')
}

fn action_run_form(mut w simplegui.SimpleWindow, state &DesignerState) {
	w.set_status('Launching live form preview for ${state.spec.title}.')
	launch_preview_window(state.spec)
}

fn main() {
	mut state := &DesignerState{
		spec: simplegui.get_default_form_spec()
	}

	screenshot_mode := os.getenv('SCREENSHOT_MODE') == '1'
	capture_path := os.getenv('SIMPLEGUI_CAPTURE')

	mut win := simplegui.new_simple_window('SimpleGUI RAD Visual UI Designer (Delphi & VB Inspired)',
		1680, 960)
	win.set_responsive_layout(true)
	if capture_path == '' && !screenshot_mode {
		win.set_fullscreen(true)
	}

	win.set_background_color('#060911')
		.set_font_color('#f1f5f9')
		.set_padding(4)
		.set_spacing(4)

	win.add_heading('RAD Studio Workspace')
	win.add_label('workspace_intro',
		'Design forms in a familiar RAD flow: pick a template, tune properties, auto-arrange multi-column grids, and preview live windows.')
	win.set_control_font_size('workspace_intro', 11)

	win.add_toolbar_item('tb_code', 'Copy V Code',
		'Click to copy generated V source code to your clipboard so you can paste and run it in V',
		'doc.on.doc')
	win.add_toolbar_item('tb_copy_split', 'Copy Split UI',
		'Copy generated split form_ui.v UI source code to your clipboard (pair with form_events.v)',
		'rectangle.split.2x1')
	win.add_toolbar_item('tb_html', 'Copy HTML',
		'Click to copy generated HTML and CSS code to save as a webpage or open in a browser',
		'globe')
	win.add_toolbar_item('tb_save_project', 'Save Project',
		'Save round-trip project (form_ui.v, form_events.v, form_spec.json) to a folder while preserving existing event handlers',
		'square.and.arrow.down')
	win.add_toolbar_item('tb_open_project', 'Open Project',
		'Open a saved round-trip project folder (form_spec.json) into the designer',
		'folder')
	win.add_toolbar_item('tb_run', 'Test Run Form',
		'Click to launch an interactive live preview window to test your form design',
		'play.circle.fill')

	win.on_toolbar_click('tb_code', fn [state] (mut w simplegui.SimpleWindow) {
		action_copy_v_code(mut w, state)
	})

	win.on_toolbar_click('tb_copy_split', fn [state] (mut w simplegui.SimpleWindow) {
		action_copy_split_ui(mut w, state)
	})

	win.on_toolbar_click('tb_html', fn [state] (mut w simplegui.SimpleWindow) {
		action_copy_html(mut w, state)
	})

	win.on_toolbar_click('tb_save_project', fn [state] (mut w simplegui.SimpleWindow) {
		action_save_project(mut w, state)
	})

	win.on_toolbar_click('tb_open_project', fn [mut state] (mut w simplegui.SimpleWindow) {
		action_open_project(mut w, mut state)
	})

	win.on_toolbar_click('tb_run', fn [state] (mut w simplegui.SimpleWindow) {
		action_run_form(mut w, state)
	})

	win.begin_row('project_toolbar_row')
	win.add_button('btn_save_project', 'Save Project')
		.on_click('btn_save_project', fn [state] (mut w simplegui.SimpleWindow) {
			action_save_project(mut w, state)
		})
	win.add_button('btn_open_project', 'Open Project')
		.on_click('btn_open_project', fn [mut state] (mut w simplegui.SimpleWindow) {
			action_open_project(mut w, mut state)
		})
	win.add_button('btn_copy_split', 'Copy Split UI')
		.on_click('btn_copy_split', fn [state] (mut w simplegui.SimpleWindow) {
			action_copy_split_ui(mut w, state)
		})
	win.add_button('btn_copy_v', 'Copy V Code')
		.on_click('btn_copy_v', fn [state] (mut w simplegui.SimpleWindow) {
			action_copy_v_code(mut w, state)
		})
	win.add_button('btn_copy_html', 'Copy HTML')
		.on_click('btn_copy_html', fn [state] (mut w simplegui.SimpleWindow) {
			action_copy_html(mut w, state)
		})
	win.add_button('btn_test_run', 'Test Run Form')
		.on_click('btn_test_run', fn [state] (mut w simplegui.SimpleWindow) {
			action_run_form(mut w, state)
		})
	win.end_row()

	win.on_change('designer_canvas', fn [mut state] (mut w simplegui.SimpleWindow, value string) {
		if value.starts_with('run_spec:') {
			js := value.all_after('run_spec:')
			mut spec := simplegui.form_spec_from_json(js)
			if spec.controls.len > 0 || spec.title.len > 0 {
				state.spec = spec
			}
			w.set_status('Launching live form preview for ${state.spec.title}.')
			launch_preview_window(state.spec)
		} else if value.starts_with('spec_update:') {
			js := value.all_after('spec_update:')
			mut spec := simplegui.form_spec_from_json(js)
			if spec.controls.len > 0 || spec.title.len > 0 {
				state.spec = spec
			}
		} else if value == 'run_form' {
			w.set_status('Launching live form preview for ${state.spec.title}.')
			launch_preview_window(state.spec)
		} else if value.starts_with('template:') {
			tpl := value.all_after('template:')
			if tpl == 'login' {
				state.spec = simplegui.get_login_form_spec()
			} else if tpl == 'dash' {
				state.spec = simplegui.get_dashboard_form_spec()
			} else if tpl == 'settings' {
				state.spec = simplegui.get_settings_form_spec()
			} else if tpl == 'checkout' {
				state.spec = simplegui.get_checkout_form_spec()
			} else if tpl == 'crud' {
				state.spec = simplegui.get_crud_form_spec()
			} else if tpl == 'ticket' {
				state.spec = simplegui.get_ticket_form_spec()
			} else if tpl == 'api_tester' {
				state.spec = simplegui.get_api_form_spec()
			} else if tpl == 'media' {
				state.spec = simplegui.get_media_form_spec()
			} else if tpl == 'profile' {
				state.spec = simplegui.get_profile_form_spec()
			} else {
				state.spec = simplegui.get_default_form_spec()
			}
			w.toast('Loaded ${tpl} template')
			w.set_status('${tpl} template loaded.')
		}
	})

	win.add_html_view('designer_canvas', simplegui.compile_designer_html(state.spec))
	win.set_control_width('designer_canvas', 1660)
	win.set_control_height('designer_canvas', 800)
	win.set_control_expand_fill('designer_canvas', true)

	win.set_status('Delphi/VB/Lazarus RAD Studio loaded. Auto-arrange 2-Column and 3-Column layouts ready.')

	if capture_path != '' {
		if screenshot_mode {
			win.after(1600, fn [capture_path] (mut w simplegui.SimpleWindow) {
				w.capture_screenshot(capture_path)
				w.set_status('UI Designer screenshot captured.')
				w.after(400, fn (mut w2 simplegui.SimpleWindow) {
					w2.close()
					exit(0)
				})
			})
		} else {
			win.after(800, fn [state] (mut w simplegui.SimpleWindow) {
				launch_preview_window(state.spec)
			})
		}
	}

	win.run()
}

fn render_preview_control(mut prev_win simplegui.SimpleWindow, c simplegui.ControlSpec) {
	match c.control_type {
		'button' {
			prev_win.add_button(c.id, c.text)
		}
		'label' {
			prev_win.add_label(c.id, c.text)
		}
		'input' {
			prev_win.add_input(c.id, c.text)
		}
		'password' {
			prev_win.add_password(c.id, c.text)
		}
		'textarea' {
			prev_win.add_textarea(c.id, c.text)
		}
		'checkbox' {
			prev_win.add_checkbox(c.id, c.text, c.checked)
		}
		'switch' {
			prev_win.add_switch(c.id, c.text, c.checked)
		}
		'slider' {
			prev_win.add_slider(c.id, c.value)
		}
		'color' {
			col := if c.font_color.len > 0 && c.font_color != '#ffffff' {
				c.font_color
			} else {
				'#38bdf8'
			}
			prev_win.add_color_well(c.id, col)
		}
		'date' {
			prev_win.add_date_picker(c.id, c.text)
		}
		'number' {
			prev_win.add_number(c.id, c.value)
		}
		'mode' {
			prev_win.add_mode_control(c.id, c.text)
		}
		'image' {
			prev_win.add_image(c.id, c.text)
		}
		'table' {
			prev_win.add_table(c.id, ['ID', 'Item Name', 'Status'])
		}
		'progress' {
			prev_win.add_progress_indicator(c.id, c.value)
		}
		'panel' {
			prev_win.add_heading('📦 ${c.text}')
		}
		'radio' {
			prev_win.add_radio(c.id, c.text, c.checked)
		}
		'divider' {
			prev_win.add_vertical_spacer(6)
		}
		'badge' {
			prev_win.add_label(c.id, '🏷️ ${c.text}')
		}
		'search' {
			prev_win.add_search_field(c.id, c.text)
		}
		// Integrated Form Controls (Label + Input/Control)
		'form_field' {
			prev_win.add_form_field(c.text, c.id, 'Sample Input')
		}
		'form_textarea' {
			prev_win.add_form_textarea(c.text, c.id, 'Multi-line notes...')
		}
		'form_password' {
			prev_win.add_form_password(c.text, c.id, 'password123')
		}
		'form_number' {
			prev_win.add_form_number(c.text, c.id, c.value)
		}
		'form_slider' {
			prev_win.add_form_slider(c.text, c.id, c.value)
		}
		'form_dropdown' {
			prev_win.add_form_dropdown(c.text, c.id, ['Option 1', 'Option 2', 'Option 3'],
				'Option 1')
		}
		'form_date' {
			prev_win.add_form_date_picker(c.text, c.id, '2026-07-22')
		}
		'form_progress' {
			prev_win.add_form_progress(c.text, c.id, c.value)
		}
		'form_switch' {
			prev_win.add_form_switch(c.text, c.id, 'Enable Alerts', c.checked)
		}
		'form_link' {
			prev_win.add_form_link(c.text, c.id, 'View Documentation', 'https://github.com')
		}
		// Demo Controls & Widgets
		'rating' {
			prev_win.add_rating(c.id, c.value / 20)
		}
		'stepper' {
			prev_win.add_stepper(c.id, 0, 100, 1, c.value)
		}
		'tag' {
			prev_win.add_token_field(c.id, 'vlang,gui,simplegui')
		}
		'path' {
			prev_win.add_path_control(c.id, '/Users/developer/Projects/vlang_simplegui')
		}
		'drop_zone' {
			prev_win.add_drop_zone(c.id, c.text)
		}
		'circular_progress' {
			prev_win.add_circular_progress(c.id, c.value, 0, 100)
		}
		'metric_meter' {
			prev_win.add_metric_meter(c.id, c.text, c.value, 0, 100, '%')
		}
		'status_indicator' {
			prev_win.add_status_indicator(c.id, c.text, 'online')
		}
		'metric_card' {
			prev_win.add_metric_card(c.id, c.text, '$48.2K', '+12%', 'vs previous month')
		}
		'alert_banner' {
			prev_win.add_alert_banner(c.id, c.text, 'System update completed successfully.', 'info')
		}
		'code_view' {
			prev_win.add_code_view(c.id, 'v', 'fn main() {\n  println("Hello SimpleGUI")\n}', 100)
		}
		'image_compare_slider' {
			prev_win.add_image_compare_slider(c.id, 'SDR WIREFRAME', 'METAL 3 PBR HDR', 52.0, 140)
		}
		'qr_code' {
			prev_win.add_qr_code(c.id, 'https://vlang.io', c.text, 145)
		}
		'rich_text_editor' {
			prev_win.add_rich_text_editor(c.id, c.text, 'Rich WYSIWYG Document Ready.', 135)
		}
		'multi_select' {
			prev_win.add_multi_select(c.id, c.text, ['Metal 3', 'CoreAnimation', 'SwiftUI', 'AppKit'], ['Metal 3'])
		}
		'file_upload_list' {
			prev_win.add_file_upload_list(c.id, c.text, ['macos_arm64.pkg', 'hdr_shaders.metallib'], [
				'14.2 MB',
				'8.6 MB',
			], [100.0, 68.0], 125)
		}
		'carousel' {
			prev_win.add_carousel(c.id, ['Metal 3 Engine', '70+ Native Controls'], [
				'120 FPS',
				'Zero Deps',
			], ['FEATURED', 'NEW'], 0, 125)
		}
		'treemap_chart' {
			prev_win.add_treemap_chart(c.id, c.text, ['GPU Shaders', 'Textures', 'Audio DSP'], [
				48.0,
				32.0,
				20.0,
			], ['#00F5D4', '#A855F7', '#FF2A85'], 145)
		}
		'box_plot_chart' {
			prev_win.add_box_plot_chart(c.id, c.text, [
				simplegui.BoxPlotSeries{'M2 Max', 4.0, 7.0, 10.0, 14.0, 19.0},
				simplegui.BoxPlotSeries{'M3 Max', 3.0, 5.5, 8.0, 11.0, 15.0},
			], 145)
		}
		'quadrant_chart' {
			prev_win.add_quadrant_chart(c.id, c.text, 'Completeness of Vision', 'Ability to Execute', [
				simplegui.QuadrantPoint{'SimpleGUI', 90.0, 94.0, 11.0, '#00F5D4'},
				simplegui.QuadrantPoint{'Electron', 58.0, 62.0, 8.0, '#F59E0B'},
			], 155)
		}
		'flame_graph' {
			prev_win.add_flame_graph(c.id, c.text, [
				simplegui.FlameSpan{'main_loop', 0, 0.0, 100.0, '#EF4444'},
				simplegui.FlameSpan{'render_pass', 1, 5.0, 68.0, '#F97316'},
			], 140)
		}
		'video_timeline' {
			prev_win.add_video_timeline(c.id, c.text, ['V1 · 4K ProRes', 'A1 · Spatial Stem',
				'FX · HDR Bloom'], 18.5, 60.0, 135)
		}
		'curve_editor' {
			prev_win.add_curve_editor(c.id, c.text, 0.25, 0.10, 0.25, 1.00, 155)
		}
		'mixer_channel_strip' {
			prev_win.add_mixer_channel_strip(c.id, c.text, ['VOX', 'SYNTH', 'BASS', 'MASTER'], [
				82.0,
				74.0,
				68.0,
				90.0,
			], [0.0, -0.15, 0.10, 0.0], 145)
		}
		'spectrogram' {
			prev_win.add_spectrogram(c.id, c.text, 'cyber_magma', 880.0, 20000.0, 135)
		}
		'attitude_indicator' {
			prev_win.add_attitude_indicator(c.id, c.text, 6.5, -12.0, 284.0, 36500.0, 165)
		}
		'schedule_planner' {
			prev_win.add_schedule_planner(c.id, c.text, [
				simplegui.ScheduleEvent{'Design Sync', 0, 9.0, 2.0, '#00F5D4'},
				simplegui.ScheduleEvent{'Metal Audit', 1, 11.0, 2.0, '#38BDF8'},
			], 140)
		}
		'mind_map' {
			prev_win.add_mind_map(c.id, c.text, ['AppKit Core', 'HDR Shaders', 'Audio Synth',
				'Form Designer'], ['NSView', 'Metal 3', '16 SFX', 'RAD'], ['#00F5D4', '#38BDF8',
				'#A855F7', '#10B981'], 135)
		}
		'er_diagram' {
			prev_win.add_er_diagram(c.id, c.text, ['users', 'projects', 'deployments'], [
				'🔑 id INT\nemail TEXT',
				'🔑 id INT\n🔗 owner_id',
				'🔑 id INT\n🔗 proj_id',
			], 135)
		}
		'query_builder' {
			prev_win.add_query_builder(c.id, 'AND', [
				simplegui.QueryRule{'region', '=', 'us-west-1'},
				simplegui.QueryRule{'latency_ms', '<', '25'},
			], 130)
		}
		'world_map_traffic' {
			prev_win.add_world_map_traffic(c.id, c.text, 'US-WEST', 11.4, 8, 145)
		}
		'gamepad_controller' {
			prev_win.add_gamepad_controller(c.id, c.text, 0.35, -0.20, -0.15, 0.45, 0b0101, 135)
		}
		'cpu_core_map' {
			prev_win.add_cpu_core_map(c.id, c.text, [78.0, 84.0, 62.0, 91.0, 45.0, 52.0, 38.0,
				67.0],
				52.4, 4.2, 135)
		}
		'radial_menu' {
			prev_win.add_radial_menu(c.id, c.text, ['BUILD', 'RUN', 'PROFILE', 'DEBUG', 'DEPLOY',
				'EXPORT'], ['🔨', '▶️', '🔥', '🐞', '🚀', '📦'], 0, 165)
		}
		'pivot_table' {
			prev_win.add_pivot_table(c.id, c.text, ['US-West', 'EU-Central', 'AP-Tokyo'], [
				'Q1',
				'Q2',
				'Q3',
				'Q4',
			], [
				[120.0, 145.0, 168.0, 194.0],
				[98.0, 112.0, 134.0, 156.0],
				[84.0, 96.0, 118.0, 142.0],
			], 140)
		}
		else {
			prev_win.add_button(c.id, c.text)
		}
	}

	mut eff_w := c.width
	if eff_w == 0 && c.min_width > 0 {
		eff_w = c.min_width
	}
	if c.min_width > 0 && eff_w > 0 && eff_w < c.min_width {
		eff_w = c.min_width
	}
	if c.max_width > 0 && eff_w > c.max_width {
		eff_w = c.max_width
	}
	if eff_w > 0 {
		prev_win.set_control_width(c.id, eff_w)
	}
	if c.height > 0 {
		prev_win.set_control_height(c.id, c.height)
	}
	if c.expand_fill && c.control_type != 'divider' {
		prev_win.set_control_expand_fill(c.id, true)
	}
	if c.font_size > 0 && c.font_size != 13 {
		prev_win.set_control_font_size(c.id, c.font_size)
	}
	if c.font_color.len > 0 {
		prev_win.set_control_font_color(c.id, c.font_color)
	}
	if c.background_color.len > 0 {
		prev_win.set_control_background_color(c.id, c.background_color)
	}
	if !c.enabled {
		prev_win.set_control_enabled(c.id, false)
	}
	if c.tooltip.len > 0 {
		prev_win.set_tooltip(c.id, c.tooltip)
	}
	if c.cursor.len > 0 && c.cursor != 'default' {
		prev_win.set_control_cursor(c.id, c.cursor)
	}
}

fn launch_preview_window(spec simplegui.FormSpec) {
	mut prev_win := simplegui.new_simple_window('Live Test Run: ${spec.title}', spec.width,
		spec.height)

	bg_col := if spec.background_color.len > 0 { spec.background_color } else { '#0f172a' }
	font_col := if spec.font_color.len > 0 { spec.font_color } else { '#f8fafc' }

	prev_win.set_background_color(bg_col)
		.set_font_color(font_col)
		.set_padding(spec.padding)
		.set_spacing(spec.spacing)

	prev_win.add_heading('${spec.title} (Live Preview)')

	mut has_hierarchy := false
	for c in spec.controls {
		if c.parent_id.trim_space() != '' || c.layout_mode.trim_space() != '' {
			has_hierarchy = true
			break
		}
	}

	if has_hierarchy {
		prev_win.load_form_spec(spec)
	} else {
		mut non_panels := []simplegui.ControlSpec{}
		mut panels := []simplegui.ControlSpec{}
		for c in spec.controls {
			if !c.visible {
				continue
			}
			if c.control_type == 'panel' {
				panels << c
			} else {
				non_panels << c
			}
		}

		mut has_col2 := false
		for c in non_panels {
			if c.x >= 420 && c.width < 550 {
				has_col2 = true
				break
			}
		}

		mut sorted_controls := non_panels.clone()
		sorted_controls.sort_with_compare(fn (a &simplegui.ControlSpec, b &simplegui.ControlSpec) int {
			dy := if a.y >= b.y { a.y - b.y } else { b.y - a.y }
			if dy > 25 {
				return if a.y < b.y { -1 } else { 1 }
			}
			return if a.x < b.x { -1 } else { 1 }
		})

		mut rows := [][]simplegui.ControlSpec{}
		mut current_row := []simplegui.ControlSpec{}
		mut current_y := -1000

		for c in sorted_controls {
			if current_row.len == 0 {
				current_row << c
				current_y = c.y
			} else {
				dy := if c.y >= current_y { c.y - current_y } else { current_y - c.y }
				if dy <= 25 {
					current_row << c
				} else {
					rows << current_row.clone()
					current_row = [c]
					current_y = c.y
				}
			}
		}
		if current_row.len > 0 {
			rows << current_row
		}

		if panels.len > 0 {
			if panels.len > 1 {
				prev_win.begin_row('panel_headers_row')
				for p in panels {
					prev_win.add_heading('📦 ${p.text}')
				}
				prev_win.end_row()
			} else {
				prev_win.add_heading('📦 ${panels[0].text}')
			}
		}

		mut spacer_idx := 0
		for r_idx, row in rows {
			if has_col2 {
				mut col1 := []simplegui.ControlSpec{}
				mut col2 := []simplegui.ControlSpec{}

				for c in row {
					if c.x >= 420 && c.width < 550 {
						col2 << c
					} else {
						col1 << c
					}
				}

				prev_win.begin_row('row_${r_idx + 1}')
				if col1.len > 0 {
					for c in col1 {
						render_preview_control(mut prev_win, c)
					}
				} else {
					spacer_idx++
					prev_win.add_label('spc_${spacer_idx}', '')
				}

				if col2.len > 0 {
					for c in col2 {
						render_preview_control(mut prev_win, c)
					}
				} else {
					spacer_idx++
					prev_win.add_label('spc_${spacer_idx}', '')
				}
				prev_win.end_row()
			} else {
				is_multi := row.len > 1
				if is_multi {
					prev_win.begin_row('row_${r_idx + 1}')
				}
				for c in row {
					render_preview_control(mut prev_win, c)
				}
				if is_multi {
					prev_win.end_row()
				}
			}
		}
	}

	for c in spec.controls {
		if h := c.event_handlers['onClick'] {
			if h.trim_space().len > 0 {
				ctrl_id := c.id
				ctrl_text := c.text
				h_name := h.trim_space()
				prev_win.on_click(ctrl_id, fn [ctrl_text, h_name] (mut w simplegui.SimpleWindow) {
					w.set_status('Executed RAD handler `${h_name}` for ${ctrl_text}')
				})
			}
		} else if c.control_type == 'button' {
			btn_id := c.id
			btn_text := c.text
			prev_win.on_click(btn_id, fn [btn_text] (mut w simplegui.SimpleWindow) {
				w.set_status('Executed default click handler for: ${btn_text}')
			})
		} else if c.control_type == 'radio' {
			radio_id := c.id
			radio_text := c.text
			mut all_radios := []string{}
			for r in spec.controls {
				if r.control_type == 'radio' {
					all_radios << r.id
				}
			}
			prev_win.on_click(radio_id, fn [radio_id, radio_text, all_radios] (mut w simplegui.SimpleWindow) {
				for r_id in all_radios {
					w.set_checked(r_id, r_id == radio_id)
				}
				w.set_status('Radio option selected: ${radio_text}')
			})
		}
		if h := c.event_handlers['onChange'] {
			if h.trim_space().len > 0 {
				ctrl_id := c.id
				ctrl_text := c.text
				h_name := h.trim_space()
				prev_win.on_change(ctrl_id, fn [ctrl_text, h_name] (mut w simplegui.SimpleWindow, val string) {
					w.set_status('Changed ${ctrl_text}: "${val}" (Handler: `${h_name}`)')
				})
			}
		}
		if h := c.event_handlers['onHover'] {
			if h.trim_space().len > 0 {
				ctrl_id := c.id
				ctrl_text := c.text
				h_name := h.trim_space()
				prev_win.on_hover(ctrl_id, fn [ctrl_text, h_name] (mut w simplegui.SimpleWindow) {
					w.set_status('Hovered: ${ctrl_text} (Handler: `${h_name}`)')
				})
			}
		}
		if h := c.event_handlers['onHoverExit'] {
			if h.trim_space().len > 0 {
				ctrl_id := c.id
				ctrl_text := c.text
				h_name := h.trim_space()
				prev_win.on_hover_exit(ctrl_id, fn [ctrl_text, h_name] (mut w simplegui.SimpleWindow) {
					w.set_status('Hover exit: ${ctrl_text} (Handler: `${h_name}`)')
				})
			}
		}
	}

	prev_win.set_status('Live form preview active for: ${spec.title}')

	capture_path := os.getenv('SIMPLEGUI_CAPTURE')
	if capture_path != '' {
		prev_win.after(2000, fn [capture_path] (mut w simplegui.SimpleWindow) {
			w.capture_screenshot(capture_path)
			w.set_status('Captured live preview screenshot.')
			w.after(400, fn (mut w2 simplegui.SimpleWindow) {
				w2.close()
				exit(0)
			})
		})
	}

	prev_win.run()
}
