package com.flores.prestamoservice.security;

import com.flores.prestamoservice.repository.UsuarioRepository;
import io.jsonwebtoken.JwtException;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;

@Component
public class JwtAuthFilter extends OncePerRequestFilter {

    @Autowired
    private JwtService jwtService;

    @Autowired
    private UsuarioRepository usuarioRepository;

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain) throws ServletException, IOException {

        String authorization = request.getHeader("Authorization");

        if (authorization != null && authorization.startsWith("Bearer ")) {
            try {
                String token = authorization.substring(7);
                var claims=jwtService.validarToken(token);
                String email=claims.getSubject();

                usuarioRepository.findByEmail(email).ifPresent(usuario -> {
                    if(!java.util.Objects.equals(claims.get("revision",Integer.class),java.util.Objects.requireNonNullElse(usuario.getRevision(),0)))return;
                    String rol = usuario.getRol();
                    if("SUSPENDIDA".equals(usuario.getEstado())) rol="SUSPENDIDO";
                    else if(!"ADMIN".equals(rol) && (usuario.getHasta()==null || usuario.getHasta().isBefore(java.time.LocalDate.now()))) rol="LECTURA";
                    var authorities = List.of(
                            new SimpleGrantedAuthority("ROLE_" + rol));

                    var authentication = new UsernamePasswordAuthenticationToken(
                            usuario.getEmail(), null, authorities);

                    SecurityContextHolder.getContext().setAuthentication(authentication);
                });
            } catch (JwtException | IllegalArgumentException e) {
                SecurityContextHolder.clearContext();
            }
        }

        filterChain.doFilter(request, response);
    }
}


