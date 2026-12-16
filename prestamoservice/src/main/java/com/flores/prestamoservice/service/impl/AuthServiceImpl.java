package com.flores.prestamoservice.service.impl;

import com.flores.prestamoservice.dto.LoginRequest;
import com.flores.prestamoservice.dto.RegistroRequest;
import com.flores.prestamoservice.dto.TokenResponse;
import com.flores.prestamoservice.entity.Usuario;
import com.flores.prestamoservice.repository.UsuarioRepository;
import com.flores.prestamoservice.security.JwtService;
import com.flores.prestamoservice.service.AuthService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.Locale;

@Service
public class AuthServiceImpl implements AuthService {

    @Autowired
    private UsuarioRepository repository;

    @Autowired
    private PasswordEncoder passwordEncoder;

    @Autowired
    private JwtService jwtService;

    @Transactional
    @Override
    public TokenResponse register(RegistroRequest request) {
        String email = normalizarEmail(request.email());

        if (repository.findByEmail(email).isPresent()) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Correo ya registrado");
        }

        Usuario usuario = new Usuario();
        usuario.setNombre(request.nombre().trim());
        usuario.setEmail(email);
        usuario.setPassword(passwordEncoder.encode(request.password()));
        usuario.setRol("PRESTAMISTA");
        usuario.setAceptado(java.time.Instant.now());
        usuario.setVersionLegal("3.0");
        usuario.setHasta(java.time.LocalDate.now().plusDays(7));
        repository.save(usuario);

        return new TokenResponse(jwtService.generarToken(email,usuario.getRevision()));
    }

    @Transactional(readOnly = true)
    @Override
    public TokenResponse login(LoginRequest request) {
        String email = normalizarEmail(request.email());

        Usuario usuario = repository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "Credenciales incorrectas"));

        if (!passwordEncoder.matches(request.password(), usuario.getPassword())) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Credenciales incorrectas");
        }

        return new TokenResponse(jwtService.generarToken(email,usuario.getRevision()));
    }

    private String normalizarEmail(String email) {
        return email.trim().toLowerCase(Locale.ROOT);
    }
}


