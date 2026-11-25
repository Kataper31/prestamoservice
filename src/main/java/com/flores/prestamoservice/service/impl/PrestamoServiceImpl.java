package com.flores.prestamoservice.service.impl;

import com.flores.prestamoservice.dto.PrestamoRequest;
import com.flores.prestamoservice.dto.PrestamoResponse;
import com.flores.prestamoservice.dto.ResumenResponse;
import com.flores.prestamoservice.entity.Prestamo;
import com.flores.prestamoservice.entity.Usuario;
import com.flores.prestamoservice.repository.PrestamoRepository;
import com.flores.prestamoservice.repository.UsuarioRepository;
import com.flores.prestamoservice.service.PrestamoService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;

@Service
public class PrestamoServiceImpl implements PrestamoService {

    @Autowired
    private PrestamoRepository repository;

    @Autowired
    private UsuarioRepository usuarioRepository;

    @Transactional(readOnly = true)
    @Override
    public List<PrestamoResponse> findAll(String email) {
        return repository.findByUsuarioEmailOrderByIdDesc(email)
                .stream()
                .map(PrestamoResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    @Override
    public PrestamoResponse findById(Long id, String email) {
        return PrestamoResponse.from(buscarPrestamo(id, email));
    }

    @Transactional
    @Override
    public PrestamoResponse create(PrestamoRequest request, String email) {
        Usuario usuario = usuarioRepository.findByEmail(email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.UNAUTHORIZED, "Prestamista no encontrado"));

        Prestamo prestamo = new Prestamo();
        prestamo.setFechaPrestamo(LocalDate.now(ZoneId.of("America/Lima")));
        prestamo.setUsuario(usuario);
        aplicarDatos(prestamo, request);

        return PrestamoResponse.from(repository.save(prestamo));
    }

    @Transactional
    @Override
    public PrestamoResponse update(Long id, PrestamoRequest request, String email) {
        Prestamo prestamo = buscarPrestamo(id, email);
        aplicarDatos(prestamo, request);
        return PrestamoResponse.from(repository.save(prestamo));
    }

    @Transactional
    @Override
    public void delete(Long id, String email) {
        Prestamo prestamo = buscarPrestamo(id, email);
        repository.delete(prestamo);
    }

    @Transactional(readOnly = true)
    @Override
    public ResumenResponse getResumen(String email) {
        List<Prestamo> prestamos = repository.findByUsuarioEmailOrderByIdDesc(email);

        BigDecimal capitalPrestado = BigDecimal.ZERO;
        BigDecimal totalPorCobrar = BigDecimal.ZERO;
        BigDecimal gananciaEsperada = BigDecimal.ZERO;

        for (Prestamo prestamo : prestamos) {
            BigDecimal total = PrestamoResponse.calcularTotal(
                    prestamo.getMonto(), prestamo.getInteres());

            capitalPrestado = capitalPrestado.add(prestamo.getMonto());
            gananciaEsperada = gananciaEsperada.add(total.subtract(prestamo.getMonto()));

            if (!Boolean.TRUE.equals(prestamo.getPagado())) {
                totalPorCobrar = totalPorCobrar.add(total);
            }
        }

        return new ResumenResponse(capitalPrestado, totalPorCobrar, gananciaEsperada);
    }

    private Prestamo buscarPrestamo(Long id, String email) {
        return repository.findByIdAndUsuarioEmail(id, email)
                .orElseThrow(() -> new ResponseStatusException(
                        HttpStatus.NOT_FOUND, "Prestamo no encontrado"));
    }

    private void aplicarDatos(Prestamo prestamo, PrestamoRequest request) {
        if (request.fechaVencimiento().isBefore(prestamo.getFechaPrestamo())) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST, "Vencimiento anterior al prestamo");
        }

        prestamo.setCliente(request.cliente().trim());
        prestamo.setDni(request.dni());
        prestamo.setMonto(request.monto());
        prestamo.setInteres(request.interes());
        prestamo.setFechaVencimiento(request.fechaVencimiento());

        if (request.pagado() != null) {
            prestamo.setPagado(request.pagado());
        }
    }
}
