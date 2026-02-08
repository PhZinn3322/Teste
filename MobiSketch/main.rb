require 'sketchup.rb'
require 'json'

module MobiSketch
  extend self

  DIALOG_WIDTH = 320
  DIALOG_HEIGHT = 620

  def show_dialog
    @dialog ||= build_dialog
    @dialog.show
  end

  def build_dialog
    dialog = UI::HtmlDialog.new(
      dialog_title: 'MobiSketch (V1)',
      preferences_key: 'MobiSketch',
      resizable: false,
      width: DIALOG_WIDTH,
      height: DIALOG_HEIGHT
    )

    html_path = File.join(__dir__, 'ui', 'index.html')
    dialog.set_file(html_path)

    dialog.add_action_callback('generate_cabinet') do |_action_context, payload|
      handle_generate(dialog, payload)
    end

    dialog.add_action_callback('export_cutlist') do |_action_context, payload|
      handle_export(dialog, payload)
    end

    dialog
  end

  def handle_generate(dialog, payload)
    data = parse_payload(dialog, payload)
    return unless data

    valid = validate_inputs(dialog, data)
    return unless valid

    model = Sketchup.active_model
    model.start_operation('MobiSketch - Gerar Armario', true)

    begin
      group = build_cabinet(model, data)
      model.commit_operation
      dialog.execute_script("setStatus('Armario gerado com sucesso.')")
      dialog.execute_script("setPreview(#{cutlist_json(data)})")
      puts "[MobiSketch] Armario criado: #{group.name}"
    rescue StandardError => e
      model.abort_operation
      report_error(dialog, "Erro ao gerar: #{e.message}")
      puts "[MobiSketch] Erro: #{e.message}"
      puts e.backtrace.join("\n")
    end
  end

  def handle_export(dialog, payload)
    data = parse_payload(dialog, payload)
    return unless data

    valid = validate_inputs(dialog, data)
    return unless valid

    csv = build_csv(data)
    filename = UI.savepanel('Salvar lista de corte', '', 'cutlist_mobisketch.csv')
    return unless filename

    begin
      File.write(filename, csv)
      dialog.execute_script("setStatus('CSV exportado com sucesso.')")
      dialog.execute_script("setPreview(#{cutlist_json(data)})")
      puts "[MobiSketch] CSV exportado: #{filename}"
    rescue StandardError => e
      report_error(dialog, "Erro ao exportar: #{e.message}")
      puts "[MobiSketch] Erro exportar CSV: #{e.message}"
    end
  end

  def parse_payload(dialog, payload)
    JSON.parse(payload)
  rescue JSON::ParserError => e
    report_error(dialog, 'Payload JSON invalido.')
    puts "[MobiSketch] JSON invalido: #{e.message}"
    nil
  end

  def validate_inputs(dialog, data)
    width = data['width'].to_f
    height = data['height'].to_f
    depth = data['depth'].to_f
    thickness = data['thickness'].to_f
    has_back = data['has_back'] ? true : false
    back_thickness = data['back_thickness'].to_f

    if [width, height, depth, thickness].any? { |v| v < 200 }
      return report_error(dialog, 'Dimensoes devem ser >= 200mm.')
    end

    if width <= thickness * 2
      return report_error(dialog, 'Largura deve ser maior que 2x espessura.')
    end

    if has_back && back_thickness < 3
      return report_error(dialog, 'Espessura do fundo deve ser >= 3mm.')
    end

    true
  end

  def build_cabinet(model, data)
    width = data['width'].to_f.mm
    height = data['height'].to_f.mm
    depth = data['depth'].to_f.mm
    thickness = data['thickness'].to_f.mm
    has_back = data['has_back'] ? true : false
    back_thickness = data['back_thickness'].to_f.mm

    group = model.active_entities.add_group
    group.name = 'MobiSketch_Cabinet'
    entities = group.entities

    side_size = [depth, thickness, height]
    left = add_box(entities, [0, 0, 0], side_size)
    left.name = 'Lateral_E'

    right_x = width - thickness
    right = add_box(entities, [right_x, 0, 0], side_size)
    right.name = 'Lateral_D'

    base_size = [width - (2 * thickness), depth, thickness]
    base = add_box(entities, [thickness, 0, 0], base_size)
    base.name = 'Base'

    top_z = height - thickness
    top = add_box(entities, [thickness, 0, top_z], base_size)
    top.name = 'Tampo'

    if has_back
      back_size = [width, back_thickness, height]
      back = add_box(entities, [0, depth - back_thickness, 0], back_size)
      back.name = 'Fundo'
    end

    group
  end

  def add_box(entities, origin, size)
    x, y, z = origin
    width, depth, height = size

    part_group = entities.add_group
    part_entities = part_group.entities

    pts = [
      Geom::Point3d.new(x, y, z),
      Geom::Point3d.new(x + width, y, z),
      Geom::Point3d.new(x + width, y + depth, z),
      Geom::Point3d.new(x, y + depth, z)
    ]

    face = part_entities.add_face(pts)
    face.pushpull(height)
    part_group
  end

  def build_csv(data)
    width = data['width'].to_f
    height = data['height'].to_f
    depth = data['depth'].to_f
    thickness = data['thickness'].to_f
    has_back = data['has_back'] ? true : false
    back_thickness = data['back_thickness'].to_f

    base_width = width - (2 * thickness)

    rows = []
    rows << 'Peca;Qtd;Largura(mm);Altura(mm);Espessura(mm)'
    rows << "Lateral;2;#{depth};#{height};#{thickness}"
    rows << "Base;1;#{base_width};#{depth};#{thickness}"
    rows << "Tampo;1;#{base_width};#{depth};#{thickness}"

    if has_back
      rows << "Fundo;1;#{width};#{height};#{back_thickness}"
    end

    rows.join("\n")
  end

  def cutlist_json(data)
    width = data['width'].to_f
    height = data['height'].to_f
    depth = data['depth'].to_f
    thickness = data['thickness'].to_f
    has_back = data['has_back'] ? true : false
    back_thickness = data['back_thickness'].to_f

    base_width = width - (2 * thickness)

    list = [
      { name: 'Lateral', qty: 2, size: "#{height} x #{depth} mm", thickness: thickness },
      { name: 'Base', qty: 1, size: "#{base_width} x #{depth} mm", thickness: thickness },
      { name: 'Tampo', qty: 1, size: "#{base_width} x #{depth} mm", thickness: thickness }
    ]

    if has_back
      list << { name: 'Fundo', qty: 1, size: "#{width} x #{height} mm", thickness: back_thickness }
    end

    JSON.generate(list)
  end

  def report_error(dialog, message)
    dialog.execute_script("setStatus('Erro: #{message}')")
    false
  end

  def setup_menu
    menu = UI.menu('Extensions')
    menu.add_item('MobiSketch (V1)') { show_dialog }
  end

  unless @menu_loaded
    setup_menu
    @menu_loaded = true
    UI.messagebox('MobiSketch carregou ✅')
  end
end
