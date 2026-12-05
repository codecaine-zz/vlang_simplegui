module main

import os
import simplegui

fn main() {
	screenshot_mode := os.getenv('SCREENSHOT_MODE') == '1'
	mut win := simplegui.new_simple_window('SimpleGUI DevTools Inspector Demo', 760, 620)
	win.auto_save_state = false
	win.set_padding(16)
	win.set_spacing(10)
	win.set_theme('Tokyo Night')

	// Sample form with diverse controls, box-model metadata, colors, dirty tracking, and validation
	win.begin_row('demo_header_row')
	win.add_badge('demo_badge', 'LIVE DEVTOOLS DEMO', 'info')
	win.add_label('demo_title', 'Workspace Configuration Form (Press Cmd+Opt+I for DevTools)')
	win.end_row()

	win.begin_group_box('demo_form_group', 'Synthetic Project Settings')

	win.begin_row('row_project')
	win.add_label('lbl_project', 'Project Name:')
	win.add_input('project_name', 'Atlas Demo')
	win.set_control_width('project_name', 260)
	win.set_control_height('project_name', 28)
	win.set_control_alignment('project_name', 'left')
	win.set_control_expand_fill('project_name', true)
	win.set_control_background_color('project_name', '#1a1b26')
	win.set_control_font_color('project_name', '#c0caf5')
	win.end_row()

	win.begin_row('row_region')
	win.add_label('lbl_region', 'Region:')
	win.add_dropdown('deploy_region', ['demo-east-1', 'demo-west-2', 'demo-eu-1'], 'demo-east-1')
	win.set_control_width('deploy_region', 180)
	win.add_label('lbl_tier', 'Tier:')
	win.add_dropdown('service_tier', ['standard', 'performance', 'sandbox'], 'standard')
	win.set_control_width('service_tier', 160)
	win.end_row()

	win.begin_row('row_endpoint')
	win.add_label('lbl_endpoint', 'API Endpoint:')
	win.add_input('api_endpoint', 'https://api.example.invalid/v2')
	win.set_control_width('api_endpoint', 320)
	win.set_error('api_endpoint', 'Demo notice: using synthetic sandbox URL')
	win.end_row()

	win.begin_row('row_toggles')
	win.add_switch('auto_telemetry', 'Enable Synthetic Telemetry', true)
	win.add_checkbox('strict_wcag', 'Enforce WCAG AA Guard', true)
	win.end_row()

	win.begin_row('row_workers')
	win.add_label('lbl_workers', 'Worker Threads:')
	win.add_slider('worker_threads', 8)
	win.set_control_width('worker_threads', 220)
	win.end_row()

	win.end_group_box()

	// Modify project_name after creation so dirty tracking is visible in DevTools
	win.set_text('project_name', 'Atlas Demo v2')

	// Populate reactive state_store with strictly synthetic demo data
	env_label := if screenshot_mode { 'demo-sandbox' } else { 'staging' }
	win.set_state('active_profile', 'demo-standard')
	win.set_state('environment', env_label)
	win.set_state('feature.devtools', 'enabled')
	win.set_state('sync_interval_ms', '2500')
	win.set_state('theme_preset', 'Tokyo Night')

	win.begin_row('demo_actions_row')
	win.add_button('btn_open_devtools', 'Open DevTools Inspector (Cmd+Opt+I)')
	win.add_button('btn_toggle_theme', 'Cycle Theme')
	win.add_button('btn_reset_form', 'Reset Dirty State')
	win.end_row()

	win.set_status('Ready — press Cmd+Opt+I or click "Open DevTools Inspector"')

	// Enable built-in DevTools (registers Cmd+Opt+I shortcut + command)
	win.enable_devtools()

	win.on_click('btn_open_devtools', fn (mut w simplegui.SimpleWindow) {
		w.open_devtools()
	})

	win.on_click('btn_toggle_theme', fn (mut w simplegui.SimpleWindow) {
		next := if w.get_theme_name() == 'Tokyo Night' { 'Apple Light' } else { 'Tokyo Night' }
		w.set_theme(next)
		w.set_state('theme_preset', next)
		w.set_status('Switched theme to ${next}')
	})

	win.on_click('btn_reset_form', fn (mut w simplegui.SimpleWindow) {
		w.commit_changes()
		w.set_status('Committed form changes (dirty flags cleared)')
	})

	// Automated DevTools open & screenshot capture when SIMPLEGUI_CAPTURE is set
	capture_path := os.getenv('SIMPLEGUI_CAPTURE')
	if capture_path != '' {
		win.after(600, fn [capture_path] (mut w simplegui.SimpleWindow) {
			inspector := w.open_devtools()
			inspector.after(450, fn [capture_path] (mut dw simplegui.SimpleWindow) {
				// Select 'project_name' (index 4) so box-model, dirty, colors, and alignment are highlighted
				dw.set_list_selected('devtools_controls_list', 4)
				dw.dispatch_event('devtools_controls_list', 'change', '4')
				dw.after(550, fn [capture_path] (mut dw2 simplegui.SimpleWindow) {
					dw2.capture_screenshot(capture_path)
					dw2.after(300, fn (mut dw3 simplegui.SimpleWindow) {
						dw3.close()
						exit(0)
					})
				})
			})
		})
	}

	win.run()
}
