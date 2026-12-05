class ApplicationService
  def initialize(**args)
    args.each { |name, value| instance_variable_set(:"@#{name}", value) }
  end

  private_class_method :new

  def self.call(**args)
    self.new(**args).call
  end

  def call
    raise NotImplementedError, "#{self.class} must implement #call"
  end
end
