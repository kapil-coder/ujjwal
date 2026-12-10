Paste everything below into Claude in Chrome (side panel), with the AiSensy tab open and logged in.

---

You are working in my logged-in AiSensy dashboard. Create 4 NEW WhatsApp template messages for my doctor's appointment website and submit each to Meta for approval.

Rules:
- Only create these 4 templates. Do not edit, delete or send any existing template, campaign, broadcast or contact.
- Do not send any message to anyone. Do not show or copy the API key.
- If a template with the same name already exists, stop and tell me.
- Show me each template filled in before you click Submit; submit after I say OK.
- If Meta/AiSensy rejects anything, tell me the exact reason; don't change the wording yourself.

Where: Manage → Template Messages → "+ New".
For every template: Category = Utility, Language = English, no buttons, no media.
Use AiSensy's "Add variable" button for {{1}}, {{2}} … and fill each sample value.

=== Template 1 ===
Name: reminder_clinic_patient
Header (text): Appointment reminder
Body:
Hello {{1}},

This is a reminder of your in-clinic appointment with Dr. Nirupama Sharma today at {{2}}.

Token: {{3}}
Clinic address: R-8/21, Raj Nagar, Ghaziabad - 201002

Please arrive 10 minutes early.
Footer: Dr. Nirupama Sharma · Evening Clinic
Samples: {{1}} Rahul Mehta | {{2}} 7:20 PM | {{3}} NS-C1210-03

=== Template 2 ===
Name: reminder_phone_patient
Header (text): Appointment reminder
Body:
Hello {{1}},

This is a reminder of your phone consultation with Dr. Nirupama Sharma today at {{2}}.

Token: {{3}}

The doctor will call you on this number. Please keep your reports handy.
Footer: Dr. Nirupama Sharma · Evening Clinic
Samples: {{1}} Rahul Mehta | {{2}} 8:35 PM | {{3}} NS-P1210-02

=== Template 3 ===
Name: reminder_walkin_doctor
Header (text): Patient arriving soon
Body:
In-clinic appointment today at {{1}}.

Patient: {{2}}
Mobile: {{3}}
Token: {{4}}
Visit: {{5}}

This is an automatic reminder from your booking page.
Samples: {{1}} 7:20 PM | {{2}} Rahul Mehta | {{3}} 9876543210 | {{4}} NS-C1210-03 | {{5}} Follow-up

=== Template 4 ===
Name: reminder_call_doctor
Header (text): Phone consultation due
Body:
Phone consultation today at {{1}}.

Please call the patient {{2}} on {{3}}.
Token: {{4}}
Visit: {{5}}

This is an automatic reminder from your booking page.
Samples: {{1}} 8:35 PM | {{2}} Rahul Mehta | {{3}} 9876543210 | {{4}} NS-P1210-02 | {{5}} New consultation

After submitting all 4: tell me the status of each (Pending / Approved / Rejected + reason).

=== Part 2 (only for templates showing APPROVED) ===
Campaigns → "+ Launch" → "API Campaign". One campaign per approved template:
- Campaign name = exactly the template name
- Select that template; variables dynamic / filled by API; no media; set Live.
Then list the campaigns with their exact names and status.
