require 'sketchup.rb'
require 'extensions.rb'

module MobiSketch
  PLUGIN_ID = 'mobisketch'.freeze
  PLUGIN_NAME = 'MobiSketch (V1)'.freeze

  unless file_loaded?(__FILE__)
    extension = SketchupExtension.new(PLUGIN_NAME, 'MobiSketch/main')
    extension.description = 'Gera armario reto parametrico e exporta lista de corte.'
    extension.version = '1.0.0'
    extension.creator = 'MobiSketch'
    Sketchup.register_extension(extension, true)
    file_loaded(__FILE__)
  end
end
