
package uts.edu.dae.security;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.Arrays;
import java.util.List;

@Configuration
public class SecurityConfig {

    private final FirebaseAuthFilter firebaseAuthFilter;

    @Value("${cors.allowed-origins}")
    private String allowedOrigins;

    public SecurityConfig(FirebaseAuthFilter firebaseAuthFilter) {
        this.firebaseAuthFilter = firebaseAuthFilter;
    }

    @Bean
    public SecurityFilterChain filterChain(HttpSecurity http) throws Exception {

        http
            // Desactivar CSRF porque utilizamos autenticación mediante tokens
            .csrf(AbstractHttpConfigurer::disable)

            // Configuración CORS
            .cors(cors -> cors.configurationSource(corsConfigurationSource()))

            // Aplicación sin sesiones de servidor
            .sessionManagement(session ->
                session.sessionCreationPolicy(SessionCreationPolicy.STATELESS)
            )

            .httpBasic(AbstractHttpConfigurer::disable)
            .formLogin(AbstractHttpConfigurer::disable)

            // Reglas de autorización
            .authorizeHttpRequests(auth -> auth

                // Archivos principales del frontend
                .requestMatchers(
                    "/",
                    "/index.html",
                    "/admin.html",
                    "/favicon.ico"
                ).permitAll()

                // Recursos estáticos
                .requestMatchers(
                    "/css/**",
                    "/js/**",
                    "/images/**",
                    "/img/**",
                    "/assets/**",
                    "/fonts/**",
                    "/webjars/**"
                ).permitAll()

                // Archivos públicos y salud del servicio
                .requestMatchers(
                    "/api/public/**",
                    "/actuator/health"
                ).permitAll()

                // Permitir solicitudes previas de CORS
                .requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()

                // Administración: solamente ADMIN
                .requestMatchers("/api/admin/**").hasRole("ADMIN")

                // Empresas: EMPRESA o ADMIN
                .requestMatchers("/api/empresa/**")
                    .hasAnyRole("EMPRESA", "ADMIN")

                // Las demás API requieren autenticación
                .requestMatchers("/api/**").authenticated()

                // Bloquear cualquier otra ruta
                .anyRequest().denyAll()
            )

            // Filtro de autenticación Firebase
            .addFilterBefore(
                firebaseAuthFilter,
                UsernamePasswordAuthenticationFilter.class
            );

        return http.build();
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource() {

        CorsConfiguration config = new CorsConfiguration();

        config.setAllowedOrigins(
            Arrays.asList(allowedOrigins.split(","))
        );

        config.setAllowedMethods(
            List.of(
                "GET",
                "POST",
                "PUT",
                "DELETE",
                "PATCH",
                "OPTIONS"
            )
        );

        config.setAllowedHeaders(List.of("*"));

        config.setAllowCredentials(true);

        UrlBasedCorsConfigurationSource source =
            new UrlBasedCorsConfigurationSource();

        source.registerCorsConfiguration("/**", config);

        return source;
    }
}
