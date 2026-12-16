let
  formats = "it_IT.UTF-8";
in
{
  flake.modules.nixos.locale = {
    time.timeZone = "Europe/Rome";

    # English for language/messages, Italian for formats (dates, numbers, money…).
    i18n = {
      defaultLocale = "en_US.UTF-8";
      extraLocaleSettings = {
        LC_ADDRESS = formats;
        LC_IDENTIFICATION = formats;
        LC_MEASUREMENT = formats;
        LC_MONETARY = formats;
        LC_NAME = formats;
        LC_NUMERIC = formats;
        LC_PAPER = formats;
        LC_TELEPHONE = formats;
        LC_TIME = formats;
      };
    };

    # Italian keyboard: text console and graphical sessions (unused where there is none).
    console.keyMap = "it";
    services.xserver.xkb.layout = "it";
  };
}
