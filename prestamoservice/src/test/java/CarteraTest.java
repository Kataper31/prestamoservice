import com.flores.prestamoservice.PrestamoserviceApplication;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.test.web.servlet.MockMvc;
import com.fasterxml.jackson.databind.ObjectMapper;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@SpringBootTest(classes=PrestamoserviceApplication.class,properties={
 "spring.datasource.url=jdbc:h2:mem:prueba;MODE=PostgreSQL",
 "spring.datasource.username=sa","spring.jpa.hibernate.ddl-auto=create-drop","spring.datasource.password=",
 "app.jwt.secret=secreto-temporal-solo-para-la-prueba-en-memoria"})
@AutoConfigureMockMvc
class CarteraTest {
 @Autowired MockMvc api;
 String cuenta(String usuario) throws Exception {
  String json=api.perform(post("/auth/register").contentType("application/json")
    .content("""
    {"conforme":true,"nombre":"Prueba","email":"%s@test.com","password":"prueba123"}
    """.formatted(usuario))).andExpect(status().is2xxSuccessful()).andReturn().getResponse().getContentAsString();
  return "Bearer "+new ObjectMapper().readTree(json).get("token").asText();
 }
 @Test void ciclo() throws Exception {
  String a=cuenta("uno"), b=cuenta("dos"), h="Authorization", tipo="application/json";
  api.perform(get("/clientes")).andExpect(status().isUnauthorized());
  api.perform(post("/clientes").header(h,a).contentType(tipo).content("""
   {"informado":true,"nombre":"Luz","dni":"12345678"}
   """)).andExpect(status().isOk());
  String datos="""
    {"clienteId":1,"capital":10000,"interes":1000,"semanas":3,"inicio":"2026-01-01"}
    """;
  api.perform(post("/prestamos").header(h,b).contentType(tipo).content(datos)).andExpect(status().isNotFound());
  api.perform(post("/prestamos").header(h,a).contentType(tipo).content(datos))
    .andExpect(jsonPath("$.cuotas[2].monto").value(3668)).andExpect(jsonPath("$.cuotas[0].vence").value("2026-01-08"));
  api.perform(get("/prestamos/1").header(h,b)).andExpect(status().isNotFound());
  String pago="""
    {"monto":6000,"metodo":"Yape","fecha":"2026-01-02"}
    """;
  api.perform(post("/prestamos/1/pagos").header(h,a).contentType(tipo).content(pago))
   .andExpect(jsonPath("$.saldo").value(5000)).andExpect(jsonPath("$.cuotas[1].pagado").value(2334));
  api.perform(post("/prestamos/1/pagos").header(h,a).contentType(tipo).content(pago)).andExpect(status().isBadRequest());
  api.perform(put("/prestamos/1/pagos/1/anular").header(h,a).contentType(tipo).content("""
    {"motivo":"Duplicado"}
    """)).andExpect(jsonPath("$.saldo").value(11000));

  api.perform(get("/admin/negocios").header(h,a)).andExpect(status().isForbidden());
  api.perform(get("/prestamos").header(h,"Bearer invalido")).andExpect(status().isUnauthorized());
  String objeto="""
  {"tipo":"GARANTIA","objeto":"Samsung A54","categoria":"Celular","clienteId":1,"prestamoId":1,"saldoEsperado":11000,
  "oferta":8000,"valor":15000,"plazo":30,"interes":500,"confirmado":true,"acuerdo":"Firmado","fotos":[]}
  """;
  api.perform(post("/bienes").header(h,a).contentType(tipo).content(objeto)).andExpect(status().isOk());
  api.perform(get("/bienes/1").header(h,b)).andExpect(status().isNotFound());
  api.perform(get("/prestamos/resumen").header(h,a)).andExpect(jsonPath("$.saldo").value(11000));
  api.perform(post("/prestamos/1/planes").header(h,a).contentType(tipo).content("""
    {"saldo":11000,"cantidad":2,"dias":15,"primero":"2027-01-01","motivo":"Ampliación","confirmado":true}
    """)).andExpect(jsonPath("$.cuotas[1].monto").value(5500));
  api.perform(post("/bienes").header(h,a).contentType(tipo).content(objeto.replace("GARANTIA","DACION")))
    .andExpect(jsonPath("$.excedente").value(0));
  api.perform(get("/prestamos/1").header(h,a)).andExpect(jsonPath("$.saldo").value(3000));
  api.perform(post("/bienes").header(h,a).contentType(tipo).content(objeto.replace("GARANTIA","DACION").replace("11000","3000")))
    .andExpect(jsonPath("$.excedente").value(5000));
  api.perform(get("/prestamos/1").header(h,a)).andExpect(jsonPath("$.saldo").value(0));
  api.perform(put("/bienes/1/cerrar").header(h,a).contentType(tipo).content("""
    {"evidencia":"Firma del cliente"}
    """)).andExpect(jsonPath("$.estado").value("Devuelto"));
  api.perform(post("/bienes").header(h,a).contentType(tipo).content(objeto.replace("GARANTIA","EMPENO")))
    .andExpect(jsonPath("$.prestamoId").value(2));
  api.perform(get("/prestamos/resumen").header(h,a)).andExpect(jsonPath("$.saldo").value(8400));

  var raw=api.perform(post("/cuenta/respaldo").header(h,a).contentType(tipo).content("""
   {"password":"prueba123"}
   """)).andExpect(status().isOk()).andReturn().getResponse().getContentAsString();
  String recovery="""
   {"email":"uno@test.com","password":"claveNueva123","codigo":"%s"}
   """.formatted(new ObjectMapper().readTree(raw).get("codigo").asText());
  api.perform(post("/auth/recuperar").contentType(tipo).content(recovery)).andExpect(status().isOk());
  api.perform(post("/auth/recuperar").contentType(tipo).content(recovery)).andExpect(status().isBadRequest());
  api.perform(get("/clientes").header(h,a)).andExpect(status().isUnauthorized());
 }
}
