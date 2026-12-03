```
From:        Kevin Mensah <kevin.mensah@skyline-erp.example>
To:          support@invoicely-lite.example
Cc:          it@zahramedical.example
Date:        Mon, 07 Dec 2026 11:30 +0400
Subject:     Zahra Medical - invoices "Submitted" but buyer not receiving them
Attachments: samples/zahra-medical-batch-1207.xlsx
```

Hi team,

Kevin from Skyline ERP Integrations here. We look after the ERP connector for Zahra Medical Supplies FZE.

Our connector pushed this morning's batch for Zahra Medical (40 invoices, file attached) to your import endpoint. The connector got an HTTP 201 back, so from our side the hand-off was successful. In the portal the invoices show as "Submitted".

However, Zahra's customer, Emirates Palm Hospital, says most of these invoices have not arrived on their side. They received a few, not the rest.

A few things I noticed:

- The "ASP reference" field in the portal is empty for a lot of the invoices.
- Nothing in our connector logs shows an error.

Two questions:

1. Is Invoicely losing invoices somewhere between the portal and the network? Where are the rest of them?
2. Should we resend the batch from the connector? I'd rather not create duplicates at the hospital, so I'll hold off until I hear from you.

Happy to share connector logs or jump on a call if useful. Zahra's AR team would like an answer today if possible, as the hospital's payment run is this week.

Thanks,

Kevin Mensah
Integration Consultant
Skyline ERP Integrations
