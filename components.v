module simplegui

import json2
import os
import strings

// ComponentBuilder builds scoped UI controls and event bindings within a ComponentContext.
pub type ComponentBuilder = fn (mut ctx ComponentContext)

// ComponentEventCallback is the callback signature for component-level custom events.
pub type ComponentEventCallback = fn (mut win SimpleWindow, payload string)

// ComponentContext provides isolated ID namespacing, control wrappers, scoped state, and event emission.
@[heap]
pub struct ComponentContext {
pub mut:
	win    &SimpleWindow = unsafe { nil }
	prefix string
	props  map[string]string
}

// ScopedComponent is an alias for ComponentContext.
pub type ScopedComponent = ComponentContext

// ComponentPrefab represents a reusable designer control group that can be saved, loaded, and instantiated.
pub struct ComponentPrefab {
pub mut:
	name        string
	description string
	version     string = '1.0'
	width       int
	height      int
	props       map[string]string
	controls    []ControlSpec
}

fn normalize_component_prefix(prefix string) string {
	return prefix.trim_space().trim('.')
}

fn component_event_control_key(prefix string) string {
	return '__component__:${normalize_component_prefix(prefix)}'
}

fn component_event_name(event string) string {
	return 'component_event:${event.trim_space()}'
}

fn component_mounted_state_key(prefix string) string {
	return '__component_mounted__:${normalize_component_prefix(prefix)}'
}

// mount creates a scoped ComponentContext for `prefix` and `props`, executes `builder`, and returns the context.
pub fn (win &SimpleWindow) mount(prefix string, props map[string]string, builder ComponentBuilder) &ComponentContext {
	clean_prefix := normalize_component_prefix(prefix)
	mut ctx := &ComponentContext{
		win:    unsafe { &SimpleWindow(win) }
		prefix: clean_prefix
		props:  props.clone()
	}
	if clean_prefix != '' {
		unsafe {
			mut w := &SimpleWindow(win)
			w.state_store[component_mounted_state_key(clean_prefix)] = 'true'
		}
	}
	if builder != unsafe { nil } {
		builder(mut ctx)
	}
	return ctx
}

// mount mounts a nested child component under this component's namespace (`ctx.id(sub_prefix)`).
pub fn (ctx &ComponentContext) mount(sub_prefix string, props map[string]string, builder ComponentBuilder) &ComponentContext {
	if ctx.win == unsafe { nil } {
		return &ComponentContext{
			prefix: ctx.id(normalize_component_prefix(sub_prefix))
			props:  props.clone()
		}
	}
	return ctx.win.mount(ctx.id(normalize_component_prefix(sub_prefix)), props, builder)
}

// is_component_mounted returns true if a component with `prefix` has been mounted on this window.
pub fn (win &SimpleWindow) is_component_mounted(prefix string) bool {
	clean_prefix := normalize_component_prefix(prefix)
	if clean_prefix == '' {
		return false
	}
	return win.state_store[component_mounted_state_key(clean_prefix)] == 'true'
}

// id namespaces a local control or state identifier with the component's prefix (e.g. 'zip' -> 'shipping.zip').
pub fn (ctx &ComponentContext) id(local_id string) string {
	clean_local := local_id.trim_space()
	if ctx.prefix == '' {
		return clean_local
	}
	if clean_local == '' {
		return ctx.prefix
	}
	return '${ctx.prefix}.${clean_local}'
}

fn (ctx &ComponentContext) resolve_control_id(local_id string, fallback_kind string) string {
	if local_id.trim_space() == '' {
		idx := if ctx.win != unsafe { nil } { ctx.win.controls.len } else { 0 }
		return ctx.id('${fallback_kind}_${idx}')
	}
	return ctx.id(local_id)
}

// prop returns a component prop value by key, or the optional default fallback if absent.
pub fn (ctx &ComponentContext) prop(key string, default_val ...string) string {
	if key in ctx.props {
		return ctx.props[key]
	}
	return if default_val.len > 0 { default_val[0] } else { '' }
}

// has_prop returns true if `key` was supplied in the component's props map.
pub fn (ctx &ComponentContext) has_prop(key string) bool {
	return key in ctx.props
}

// has_control returns true if a scoped control with `local_id` exists in the parent window.
pub fn (ctx &ComponentContext) has_control(local_id string) bool {
	if ctx.win == unsafe { nil } {
		return false
	}
	return ctx.win.has_control(ctx.id(local_id))
}

// Scoped Control Wrappers

// add_label adds a namespaced label control to the parent window.
pub fn (ctx &ComponentContext) add_label(local_id string, text string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_label(ctx.resolve_control_id(local_id, 'label'), text)
	}
	return ctx
}

// add_input adds a namespaced text input control to the parent window.
pub fn (ctx &ComponentContext) add_input(local_id string, value string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_input(ctx.resolve_control_id(local_id, 'input'), value)
	}
	return ctx
}

// add_button adds a namespaced button control to the parent window.
pub fn (ctx &ComponentContext) add_button(local_id string, title string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_button(ctx.resolve_control_id(local_id, 'button'), title)
	}
	return ctx
}

// add_checkbox adds a namespaced checkbox control to the parent window.
pub fn (ctx &ComponentContext) add_checkbox(local_id string, label string, checked bool) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_checkbox(ctx.resolve_control_id(local_id, 'checkbox'), label, checked)
	}
	return ctx
}

// add_switch adds a namespaced toggle switch control to the parent window.
pub fn (ctx &ComponentContext) add_switch(local_id string, label string, checked bool) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_switch(ctx.resolve_control_id(local_id, 'switch'), label, checked)
	}
	return ctx
}

// add_dropdown adds a namespaced dropdown control to the parent window.
pub fn (ctx &ComponentContext) add_dropdown(local_id string, items []string, selected string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_dropdown(ctx.resolve_control_id(local_id, 'dropdown'), items, selected)
	}
	return ctx
}

// add_slider adds a namespaced slider control to the parent window.
pub fn (ctx &ComponentContext) add_slider(local_id string, value int) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_slider(ctx.resolve_control_id(local_id, 'slider'), value)
	}
	return ctx
}

// add_password adds a namespaced password input control to the parent window.
pub fn (ctx &ComponentContext) add_password(local_id string, value string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_password(ctx.resolve_control_id(local_id, 'password'), value)
	}
	return ctx
}

// add_textarea adds a namespaced multi-line textarea control to the parent window.
pub fn (ctx &ComponentContext) add_textarea(local_id string, value string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_textarea(ctx.resolve_control_id(local_id, 'textarea'), value)
	}
	return ctx
}

// add_number adds a namespaced numeric input control to the parent window.
pub fn (ctx &ComponentContext) add_number(local_id string, value int) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.add_number(ctx.resolve_control_id(local_id, 'number'), value)
	}
	return ctx
}

// Scoped Getters, Setters & State Store

// get_text retrieves the text/string value of the scoped control `local_id`.
pub fn (ctx &ComponentContext) get_text(local_id string) string {
	if ctx.win == unsafe { nil } {
		return ''
	}
	return ctx.win.get_text(ctx.id(local_id))
}

// set_text updates the text/string value of the scoped control `local_id`.
pub fn (ctx &ComponentContext) set_text(local_id string, text string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.set_text(ctx.id(local_id), text)
	}
	return ctx
}

// get_checked retrieves the boolean checked state of the scoped control `local_id`.
pub fn (ctx &ComponentContext) get_checked(local_id string) bool {
	if ctx.win == unsafe { nil } {
		return false
	}
	return ctx.win.get_checked(ctx.id(local_id))
}

// set_checked updates the boolean checked state of the scoped control `local_id`.
pub fn (ctx &ComponentContext) set_checked(local_id string, checked bool) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.set_checked(ctx.id(local_id), checked)
	}
	return ctx
}

// get_value retrieves the string value of the scoped control `local_id`.
pub fn (ctx &ComponentContext) get_value(local_id string) string {
	if ctx.win == unsafe { nil } {
		return ''
	}
	return ctx.win.get_value(ctx.id(local_id))
}

// set_value updates the string value of the scoped control `local_id` and dispatches a change event.
pub fn (ctx &ComponentContext) set_value(local_id string, value string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.set_value(ctx.id(local_id), value)
	}
	return ctx
}

// get_value_int retrieves the integer value of the scoped control `local_id`.
pub fn (ctx &ComponentContext) get_value_int(local_id string) int {
	if ctx.win == unsafe { nil } {
		return 0
	}
	return ctx.win.get_value_int(ctx.id(local_id))
}

// set_value_int updates the integer value of the scoped control `local_id`.
pub fn (ctx &ComponentContext) set_value_int(local_id string, val int) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.set_value_int(ctx.id(local_id), val)
	}
	return ctx
}

// set_state updates a namespaced key in `win.state_store` (`<prefix>.<key>`).
pub fn (ctx &ComponentContext) set_state(key string, val string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.set_state(ctx.id(key), val)
	}
	return ctx
}

// get_state retrieves a namespaced value from `win.state_store`, returning `default_val` if missing.
pub fn (ctx &ComponentContext) get_state(key string, default_val ...string) string {
	fallback := if default_val.len > 0 { default_val[0] } else { '' }
	if ctx.win == unsafe { nil } {
		return fallback
	}
	return ctx.win.get_state_or(ctx.id(key), fallback)
}

// has_state returns true if the namespaced key exists in `win.state_store`.
pub fn (ctx &ComponentContext) has_state(key string) bool {
	if ctx.win == unsafe { nil } {
		return false
	}
	return ctx.win.has_state(ctx.id(key))
}

// remove_state removes a namespaced key from `win.state_store`.
pub fn (ctx &ComponentContext) remove_state(key string) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.remove_state(ctx.id(key))
	}
	return ctx
}

// set_state_int updates a namespaced integer key in `win.state_store`.
pub fn (ctx &ComponentContext) set_state_int(key string, val int) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.set_state_int(ctx.id(key), val)
	}
	return ctx
}

// get_state_int retrieves a namespaced integer value from `win.state_store`.
pub fn (ctx &ComponentContext) get_state_int(key string, default_val ...int) int {
	fallback := if default_val.len > 0 { default_val[0] } else { 0 }
	if ctx.win == unsafe { nil } {
		return fallback
	}
	return ctx.win.get_state_int_or(ctx.id(key), fallback)
}

// set_state_bool updates a namespaced boolean key in `win.state_store`.
pub fn (ctx &ComponentContext) set_state_bool(key string, val bool) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.set_state_bool(ctx.id(key), val)
	}
	return ctx
}

// get_state_bool retrieves a namespaced boolean value from `win.state_store`.
pub fn (ctx &ComponentContext) get_state_bool(key string, default_val ...bool) bool {
	fallback := if default_val.len > 0 { default_val[0] } else { false }
	if ctx.win == unsafe { nil } {
		return fallback
	}
	return ctx.win.get_state_bool_or(ctx.id(key), fallback)
}

// on_state_change registers a reactive state listener on the namespaced state key `<prefix>.<key>`.
pub fn (ctx &ComponentContext) on_state_change(key string, cb StringEventCallback) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.on_state_change(ctx.id(key), cb)
	}
	return ctx
}

// Scoped Events & Component Event Emission

// on_click registers a click event handler for the scoped control `local_id`.
pub fn (ctx &ComponentContext) on_click(local_id string, callback VoidEventCallback) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.on_click(ctx.id(local_id), callback)
	}
	return ctx
}

// on_change registers a change event handler for the scoped control `local_id`.
pub fn (ctx &ComponentContext) on_change(local_id string, callback StringEventCallback) &ComponentContext {
	if ctx.win != unsafe { nil } {
		ctx.win.on_change(ctx.id(local_id), callback)
	}
	return ctx
}

// click programmatically triggers a click event on the scoped control `local_id`.
pub fn (ctx &ComponentContext) click(local_id string) bool {
	if ctx.win == unsafe { nil } {
		return false
	}
	return ctx.win.click(ctx.id(local_id))
}

// emit dispatches a component-level event with `payload` to listeners registered via `win.on_component_event`.
pub fn (ctx &ComponentContext) emit(event string, payload string) bool {
	if ctx.win == unsafe { nil } {
		return false
	}
	return ctx.win.emit_component_event(ctx.prefix, event, payload)
}

// on_component_event registers a listener callback for custom events emitted by the component mounted at `prefix`.
pub fn (win &SimpleWindow) on_component_event(prefix string, event string, cb StringEventCallback) &SimpleWindow {
	handler := ControlEventHandler{
		control_name: component_event_control_key(prefix)
		event_name:   component_event_name(event)
		string_cb:    cb
	}
	unsafe {
		mut w := &SimpleWindow(win)
		w.handlers << handler
	}
	return win
}

// emit_component_event invokes all registered listeners for `(prefix, event)` with `payload`.
pub fn (win &SimpleWindow) emit_component_event(prefix string, event string, payload string) bool {
	clean_prefix := normalize_component_prefix(prefix)
	handler_control := component_event_control_key(clean_prefix)
	handler_event := component_event_name(event)
	dispatch_key := '${handler_control.to_lower()}:${handler_event}'
	if win.dispatching_events[dispatch_key] {
		return false
	}
	unsafe {
		mut w := &SimpleWindow(win)
		w.dispatching_events[dispatch_key] = true
	}
	defer {
		unsafe {
			mut w := &SimpleWindow(win)
			w.dispatching_events.delete(dispatch_key)
		}
	}
	if win.debug_mode {
		println('[simplegui DEBUG] Component Event: "${event}" on "${clean_prefix}" (Payload: "${payload}")')
	}
	for cb in win.any_event_handlers {
		unsafe {
			mut w := &SimpleWindow(win)
			cb(mut w, clean_prefix, event, payload)
		}
	}
	sys_broadcast_event(win.title, clean_prefix, event, payload)
	mut callbacks := []StringEventCallback{}
	for h in win.handlers {
		if h.control_name == handler_control && h.event_name == handler_event
			&& h.string_cb != unsafe { nil } {
			callbacks << h.string_cb
		}
	}
	mut handled := false
	for cb in callbacks {
		unsafe {
			mut w := &SimpleWindow(win)
			cb(mut w, payload)
		}
		handled = true
	}
	return handled
}

// Component Prefabs (Reusable Designer Groups)

// to_json encodes a ComponentPrefab into a JSON string.
pub fn (p ComponentPrefab) to_json() string {
	mut sb := strings.new_builder(512)
	sb.write_string('{')
	sb.write_string('"name":${json2.encode(p.name)},')
	sb.write_string('"description":${json2.encode(p.description)},')
	sb.write_string('"version":${json2.encode(p.version)},')
	sb.write_string('"width":${p.width},')
	sb.write_string('"height":${p.height},')
	sb.write_string('"props":${json2.encode(p.props)},')
	sb.write_string('"controls":${json2.encode(p.controls)}')
	sb.write_string('}')
	return sb.str()
}

// component_prefab_from_json decodes a ComponentPrefab from a JSON string.
pub fn component_prefab_from_json(js string) !ComponentPrefab {
	return json2.decode[ComponentPrefab](js)!
}

// save_prefab atomically serializes `prefab` as JSON to `path`.
pub fn save_prefab(prefab ComponentPrefab, path string) ! {
	data := prefab.to_json()
	write_file_atomic(path, data)!
}

// load_prefab reads and decodes a ComponentPrefab JSON file from `path`.
pub fn load_prefab(path string) !ComponentPrefab {
	resolved := resolve_user_path(path)
	content := os.read_file(resolved)!
	return json2.decode[ComponentPrefab](content)!
}

// instantiate_prefab clones `prefab.controls` into `spec.controls` with namespaced IDs and shifted `(offset_x, offset_y)` coordinates.
pub fn instantiate_prefab(mut spec FormSpec, prefab ComponentPrefab, prefix string, offset_x int, offset_y int) []string {
	clean_prefix := normalize_component_prefix(prefix)
	mut added_ids := []string{cap: prefab.controls.len}
	for i, c in prefab.controls {
		mut ctrl := c
		base_id := if c.id.trim_space() != '' { c.id.trim_space() } else { 'ctrl_${i}' }
		ctrl.id = if clean_prefix != '' { '${clean_prefix}.${base_id}' } else { base_id }
		ctrl.x = c.x + offset_x
		ctrl.y = c.y + offset_y
		ctrl.event_handlers = c.event_handlers.clone()
		spec.controls << ctrl
		added_ids << ctrl.id
	}
	return added_ids
}
