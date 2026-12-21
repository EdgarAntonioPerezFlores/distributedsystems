> Registro de prueba conservado. Las direcciones de red doméstica y las rutas de cuentas locales se sustituyeron por valores de ejemplo cuando correspondía; los resultados técnicos permanecen intactos.

```text
=== 1.1 TERRAFORM LAN INIT & PLAN REPRODUCIBLE (AISLADO) ===
should now work.

If you ever set or change modules or backend configuration for Terraform,
rerun this command to reinitialize your working directory. If you forget, other
commands will detect it and remind you to do so if necessary.
Success! The configuration is valid.

                    ]
                )
              + VERSION = "v1.33.5+k3s1"
            },
          + "85af4dc6112742cc6d8afc8dfd89290b1dfddb0d66803759ec5632c7937e7d13",
        ]
    }

  # terraform_data.server will be created
  + resource "terraform_data" "server" {
      + id               = (known after apply)
      + triggers_replace = (known after apply)
    }

Plan: 4 to add, 0 to change, 0 to destroy.

─────────────────────────────────────────────────────────────────────────────

Note: You didn't use the -out option to save this plan, so Terraform can't
guarantee to take exactly these actions if you run "terraform apply" now.
```
