Pod::Spec.new do |s|
  s.name             = 'adoptive_ui'
  s.version          = '0.0.8'
  s.summary          = 'Adaptive Flutter UI utilities for phones, tablets and foldable devices.'
  s.description      = <<-DESC
Adaptive Flutter UI utilities for phones, tablets and foldable devices.
                       DESC
  s.homepage         = 'https://github.com/Mr-Vansh147/adoptive_ui'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Vansh Jariwala' => 'vansh147jariwala@gmail.com' }
  s.source           = { :path => '.' }
  s.source_files = 'adoptive_ui/Sources/adoptive_ui/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '12.0'

  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
