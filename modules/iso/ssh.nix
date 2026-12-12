{
  flake.modules.nixos.installer = {
    # sshd already runs on the installer: only allow key login, with iaco's key.
    services.openssh = {
      settings = {
        PermitRootLogin = "prohibit-password";
      };
    };

    users.users.root.openssh.authorizedKeys.keys = [
      "ecdsa-sha2-nistp384 AAAAE2VjZHNhLXNoYTItbmlzdHAzODQAAAAIbmlzdHAzODQAAABhBJW401GDvyYCMmXoroIBy7OKtdLfv5koDPaDPvlJHBuUScCLdspZU+WD2SzwCtcrvqnqMyZMJao49vd2/8hIY/JHvSuxTIcEpFJ+FsLPD/u8vJh6h1lRUwuuE500LA00mA== me@iacot.it"
    ];
  };
}
