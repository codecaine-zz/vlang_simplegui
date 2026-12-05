module main

import os
import simplegui

struct ComponentTestTracker {
mut:
	shipping_clicks  int
	billing_clicks   int
	shipping_changes []string
	billing_changes  []string
	shipping_events  []string
	billing_events   []string
	extra_events     []string
	state_updates    []string
}

fn set_step_via_alias(ctx &simplegui.ScopedComponent, step string) {
	ctx.set_state('step', step)
}

fn build_address_card(mut ctx simplegui.ComponentContext) {
	title := ctx.prop('title', 'Address')
	default_zip := ctx.prop('default_zip', '00000')
	ctx.add_label('heading', title)
		.add_input('zip', default_zip)
		.add_checkbox('residential', 'Residential', true)
		.add_switch('express', 'Express', false)
		.add_dropdown('country', ['US', 'CA', 'UK'], 'US')
		.add_slider('priority', 25)
		.add_button('apply', 'Apply')
	ctx.set_state('status', 'ready')
}

fn test_component_id_namespacing_and_props() {
	mut win := simplegui.SimpleWindow{}
	ctx := win.mount('shipping.', {
		'title':       'Shipping Address'
		'default_zip': '90210'
	}, fn (mut c simplegui.ComponentContext) {
		assert c.id('zip') == 'shipping.zip'
		assert c.id('') == 'shipping'
		assert c.prop('title') == 'Shipping Address'
		assert c.prop('missing', 'fallback') == 'fallback'
		assert c.has_prop('default_zip') == true
		assert c.has_prop('missing') == false
	})

	assert ctx.prefix == 'shipping'
	assert win.is_component_mounted('shipping') == true
	assert win.is_component_mounted('billing') == false

	// Nested component mount
	nested := ctx.mount('line1', map[string]string{}, fn (mut sub simplegui.ComponentContext) {
		sub.add_input('street', '123 Main St')
	})
	assert nested.id('street') == 'shipping.line1.street'
	assert win.has_control('shipping.line1.street') == true
}

fn test_multiple_mounted_instances_isolated_controls_and_state() {
	mut win := simplegui.SimpleWindow{}

	shipping := win.mount('shipping', {
		'title':       'Shipping'
		'default_zip': '10001'
	}, build_address_card)

	billing := win.mount('billing', {
		'title':       'Billing'
		'default_zip': '94105'
	}, build_address_card)

	// Verify isolated control IDs exist in SimpleWindow
	assert win.has_control('shipping.heading')
	assert win.has_control('shipping.zip')
	assert win.has_control('shipping.residential')
	assert win.has_control('shipping.express')
	assert win.has_control('shipping.country')
	assert win.has_control('shipping.priority')
	assert win.has_control('shipping.apply')

	assert win.has_control('billing.heading')
	assert win.has_control('billing.zip')
	assert win.has_control('billing.apply')

	// Verify initial control values are isolated
	assert shipping.get_text('heading') == 'Shipping'
	assert billing.get_text('heading') == 'Billing'
	assert shipping.get_text('zip') == '10001'
	assert billing.get_text('zip') == '94105'
	assert shipping.get_checked('residential') == true
	assert shipping.get_checked('express') == false
	assert shipping.get_value('country') == 'US'
	assert shipping.get_value_int('priority') == 25

	// Mutate shipping controls; billing must remain untouched
	shipping.set_text('zip', '60601')
	shipping.set_checked('residential', false)
	shipping.set_checked('express', true)
	shipping.set_value('country', 'CA')
	shipping.set_value_int('priority', 80)

	assert shipping.get_text('zip') == '60601'
	assert billing.get_text('zip') == '94105'
	assert shipping.get_checked('residential') == false
	assert billing.get_checked('residential') == true
	assert shipping.get_checked('express') == true
	assert billing.get_checked('express') == false
	assert shipping.get_value('country') == 'CA'
	assert billing.get_value('country') == 'US'
	assert shipping.get_value_int('priority') == 80
	assert billing.get_value_int('priority') == 25

	// Verify isolated scoped state inside win.state_store
	assert shipping.get_state('status') == 'ready'
	assert billing.get_state('status') == 'ready'
	shipping.set_state('status', 'validated')
	shipping.set_state_int('attempts', 3)
	shipping.set_state_bool('verified', true)

	assert win.get_state('shipping.status') == 'validated'
	assert win.get_state('billing.status') == 'ready'
	assert shipping.get_state('status') == 'validated'
	assert billing.get_state('status') == 'ready'
	assert shipping.get_state_int('attempts') == 3
	assert billing.get_state_int('attempts', 0) == 0
	assert shipping.get_state_bool('verified') == true
	assert billing.get_state_bool('verified') == false
	assert shipping.has_state('attempts') == true

	shipping.remove_state('attempts')
	assert shipping.has_state('attempts') == false
}

fn test_scoped_events_and_component_event_emission_isolation() {
	mut win := simplegui.SimpleWindow{}
	mut tracker := &ComponentTestTracker{}

	shipping := win.mount('shipping', {
		'default_zip': '10001'
	}, fn [mut tracker] (mut ctx simplegui.ComponentContext) {
		ctx.add_input('zip', ctx.prop('default_zip'))
		ctx.add_button('apply', 'Apply')
		ctx.on_click('apply', fn [mut tracker, ctx] (mut w simplegui.SimpleWindow) {
			tracker.shipping_clicks++
			ctx.emit('submitted', ctx.get_text('zip'))
		})
		ctx.on_change('zip', fn [mut tracker] (mut w simplegui.SimpleWindow, val string) {
			tracker.shipping_changes << val
		})
		ctx.on_state_change('step', fn [mut tracker] (mut w simplegui.SimpleWindow, val string) {
			tracker.state_updates << 'shipping:${val}'
		})
	})

	billing := win.mount('billing', {
		'default_zip': '94105'
	}, fn [mut tracker] (mut ctx simplegui.ComponentContext) {
		ctx.add_input('zip', ctx.prop('default_zip'))
		ctx.add_button('apply', 'Apply')
		ctx.on_click('apply', fn [mut tracker, ctx] (mut w simplegui.SimpleWindow) {
			tracker.billing_clicks++
			ctx.emit('submitted', ctx.get_text('zip'))
		})
		ctx.on_change('zip', fn [mut tracker] (mut w simplegui.SimpleWindow, val string) {
			tracker.billing_changes << val
		})
	})

	// Register component-level event listeners
	win.on_component_event('shipping', 'submitted', fn [mut tracker] (mut w simplegui.SimpleWindow, payload string) {
		tracker.shipping_events << payload
	})
	win.on_component_event('shipping', 'submitted', fn [mut tracker] (mut w simplegui.SimpleWindow, payload string) {
		tracker.extra_events << payload
	})
	win.on_component_event('billing', 'submitted', fn [mut tracker] (mut w simplegui.SimpleWindow, payload string) {
		tracker.billing_events << payload
	})

	// Trigger shipping input change and click
	shipping.set_text('zip', '30301')
	assert shipping.click('apply') == true

	assert tracker.shipping_clicks == 1
	assert tracker.billing_clicks == 0
	assert tracker.shipping_changes == ['30301']
	assert tracker.billing_changes.len == 0
	assert tracker.shipping_events == ['30301']
	assert tracker.extra_events == ['30301']
	assert tracker.billing_events.len == 0

	// Trigger billing click independently
	assert billing.click('apply') == true
	assert tracker.billing_clicks == 1
	assert tracker.shipping_clicks == 1
	assert tracker.billing_events == ['94105']
	assert tracker.shipping_events == ['30301']

	// Verify ScopedComponent alias and scoped state listener isolation
	set_step_via_alias(shipping, 'done')
	billing.set_state('step', 'ignored')
	assert tracker.state_updates == ['shipping:done']

	// Emitting an event with no listeners returns false
	assert billing.emit('unregistered', 'noop') == false
}

fn test_prefab_save_load_and_instantiate() {
	tmp_dir := os.join_path(os.temp_dir(), 'simplegui_prefab_test_${os.getpid()}')
	os.mkdir_all(tmp_dir) or {
		assert false
		return
	}
	defer {
		os.rmdir_all(tmp_dir) or {}
	}

	prefab_path := os.join_path(tmp_dir, 'address_card.prefab.json')
	original := simplegui.ComponentPrefab{
		name:        'AddressCard'
		description: 'Reusable postal address fields'
		version:     '1.0'
		width:       280
		height:      140
		props:       {
			'variant': 'compact'
		}
		controls:    [
			simplegui.ControlSpec{
				id:           'title'
				control_type: 'label'
				x:            0
				y:            0
				width:        200
				height:       24
				text:         'Address'
			},
			simplegui.ControlSpec{
				id:           'zip'
				control_type: 'input'
				x:            0
				y:            32
				width:        120
				height:       28
				text:         '10001'
				placeholder:  'ZIP Code'
			},
			simplegui.ControlSpec{
				id:             'apply'
				control_type:   'button'
				x:              130
				y:              32
				width:          80
				height:         28
				text:           'Apply'
				event_handlers: {
					'onClick': 'on_apply_click'
				}
			},
		]
	}

	simplegui.save_prefab(original, prefab_path) or {
		assert false
		return
	}
	assert os.exists(prefab_path)

	loaded := simplegui.load_prefab(prefab_path) or {
		assert false
		return
	}
	assert loaded.name == 'AddressCard'
	assert loaded.description == 'Reusable postal address fields'
	assert loaded.width == 280
	assert loaded.height == 140
	assert loaded.props['variant'] == 'compact'
	assert loaded.controls.len == 3
	assert loaded.controls[1].placeholder == 'ZIP Code'
	assert loaded.controls[2].event_handlers['onClick'] == 'on_apply_click'

	// Missing path should return an error
	mut failed_load := false
	_ := simplegui.load_prefab(os.join_path(tmp_dir, 'missing.json')) or {
		failed_load = true
		simplegui.ComponentPrefab{}
	}
	assert failed_load == true

	// Instantiate twice into a FormSpec with distinct prefixes and offsets
	mut spec := simplegui.FormSpec{
		title:  'Checkout Form'
		width:  800
		height: 500
	}
	shipping_ids := simplegui.instantiate_prefab(mut spec, loaded, 'shipping', 20, 40)
	billing_ids := simplegui.instantiate_prefab(mut spec, loaded, 'billing', 340, 40)

	assert shipping_ids == ['shipping.title', 'shipping.zip', 'shipping.apply']
	assert billing_ids == ['billing.title', 'billing.zip', 'billing.apply']
	assert spec.controls.len == 6

	// Check offsets and cloned event handlers
	assert spec.controls[0].id == 'shipping.title'
	assert spec.controls[0].x == 20
	assert spec.controls[0].y == 40

	assert spec.controls[2].id == 'shipping.apply'
	assert spec.controls[2].x == 150
	assert spec.controls[2].y == 72
	assert spec.controls[2].event_handlers['onClick'] == 'on_apply_click'

	assert spec.controls[3].id == 'billing.title'
	assert spec.controls[3].x == 340
	assert spec.controls[3].y == 40

	assert spec.controls[5].id == 'billing.apply'
	assert spec.controls[5].x == 470
	assert spec.controls[5].y == 72

	// Mutating one instance's event_handlers must not mutate the other or the prefab
	spec.controls[2].event_handlers['onClick'] = 'on_shipping_apply'
	assert spec.controls[5].event_handlers['onClick'] == 'on_apply_click'
	assert loaded.controls[2].event_handlers['onClick'] == 'on_apply_click'

	// Validate FormSpec has no collisions and loads cleanly into a SimpleWindow
	issues := simplegui.validate_form_spec(spec)
	assert issues.len == 0

	mut win := simplegui.SimpleWindow{}
	win.load_form_spec(spec)
	assert win.has_control('shipping.zip')
	assert win.has_control('billing.zip')
	assert win.has_control('shipping.apply')
	assert win.has_control('billing.apply')
}
