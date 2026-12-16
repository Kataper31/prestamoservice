package com.flores.prestamoservice.service;

import com.flores.prestamoservice.dto.LoginRequest;
import com.flores.prestamoservice.dto.RegistroRequest;
import com.flores.prestamoservice.dto.TokenResponse;

public interface AuthService {
    TokenResponse register(RegistroRequest request);
    TokenResponse login(LoginRequest request);
}
