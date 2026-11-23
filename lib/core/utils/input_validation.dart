bool isVietnamMobilePhone(String value) =>
    RegExp(r'^0[35789][0-9]{8}$').hasMatch(value.trim());
