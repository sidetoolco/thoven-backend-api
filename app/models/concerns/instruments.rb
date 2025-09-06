module Instruments
  extend ActiveSupport::Concern

  # Valid instruments that can be taught/learned/included in bundles
  # These are the display names used in the UI
  VALID_INSTRUMENTS = [
    "Piano",
    "Guitar",
    "Violin/Viola",
    "Cello",
    "Drums",
    "Trumpet",
    "Flute",
    "Clarinet",
    "Voice",
    "Saxophone",
    "Trombone"
  ].freeze

  # Internal instrument keys (used for bundle filtering and API)
  # These map to the display names above
  INSTRUMENT_KEYS = [
    "piano",
    "guitar",
    "violin_viola",
    "cello",
    "drums",
    "trumpet",
    "flute",
    "clarinet",
    "voice",
    "saxophone",
    "trombone"
  ].freeze

  # Mapping from internal keys to display names
  INSTRUMENT_MAPPING = INSTRUMENT_KEYS.zip(VALID_INSTRUMENTS).to_h.freeze

  # Reverse mapping from display names to internal keys
  DISPLAY_TO_KEY_MAPPING = VALID_INSTRUMENTS.zip(INSTRUMENT_KEYS).to_h.freeze

  class_methods do
    def valid_instruments
      VALID_INSTRUMENTS
    end

    def instrument_keys
      INSTRUMENT_KEYS
    end

    def instrument_mapping
      INSTRUMENT_MAPPING
    end

    def display_to_key_mapping
      DISPLAY_TO_KEY_MAPPING
    end

    # Convert display names to internal keys
    def display_names_to_keys(display_names)
      return [] if display_names.blank?
      Array(display_names).map { |name| DISPLAY_TO_KEY_MAPPING[name] }.compact
    end

    # Convert internal keys to display names
    def keys_to_display_names(keys)
      return [] if keys.blank?
      Array(keys).map { |key| INSTRUMENT_MAPPING[key] }.compact
    end
  end

  included do
    # Instance methods available to models that include this concern

    def normalize_instruments_to_keys(instrument_array)
      return [] if instrument_array.blank?
      self.class.display_names_to_keys(instrument_array)
    end

    def normalize_instruments_to_display(instrument_array)
      return [] if instrument_array.blank?
      self.class.keys_to_display_names(instrument_array)
    end
  end
end
