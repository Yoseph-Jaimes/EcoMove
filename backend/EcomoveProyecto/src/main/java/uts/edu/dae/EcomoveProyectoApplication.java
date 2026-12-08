package uts.edu.dae;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication
@EnableScheduling
public class EcomoveProyectoApplication {

    public static void main(String[] args) {
        SpringApplication.run(EcomoveProyectoApplication.class, args);
    }
}