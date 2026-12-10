Paste everything below into Claude in Chrome (side panel), with the AiSensy tab open and logged in.

---

You are working in my logged-in AiSensy dashboard (app.aisensy.com). Create 3 WhatsApp template messages for my doctor's appointment website, and submit each one to Meta for approval.

Rules:
- Only create these 3 templates. Do not edit, delete or send any existing template, campaign, broadcast or contact.
- Do not send any message to anyone.
- If a template with the same name already exists, stop and tell me.
- Ask me before clicking anything that costs money.
- Show me each template filled in before you click Submit; submit after I say OK.
- If AiSensy rejects any field (length, variable rules), tell me the exact error, don't guess a fix.

Where: Manage → Template Messages → "+ New" (or "Create Template").
For every template: Category = Utility, Language = English, Header type = Text (where given), no buttons, no media.
Variables are written {{1}}, {{2}} … Use AiSensy's "Add variable" button if typing them does not work, and fill each sample value.

=== Template 1 ===
Name: appointment_confirmed_patient
Header (text): Appointment confirmed
Body:
Hello {{1}},

Your appointment with Dr. Nirupama Sharma is confirmed.

Token: {{2}}
Type: {{3}}
Date: {{4}}
Time: {{5}}
Fee paid: Rs. {{6}}

Note: {{7}}

Please reply on this chat if you need to change your appointment.
Footer: Dr. Nirupama Sharma · Evening Clinic
Samples: {{1}} Rahul Mehta | {{2}} NS-C1210-03 | {{3}} In-clinic visit | {{4}} Thu, 10 Dec 2026 | {{5}} 7:20 PM (25 min) | {{6}} 800 | {{7}} Please arrive 10 minutes early.

=== Template 2 ===
Name: new_appointment_doctor
Header (text): New appointment booked
Body:
A new appointment has been booked.

Patient: {{1}}
Mobile: {{2}}
Type: {{3}}
Date: {{4}}
Time: {{5}}
Token: {{6}}
Amount marked paid: Rs. {{7}}
UPI ref: {{8}}

Please check your UPI app to match the payment.
Footer: (none)
Samples: {{1}} Rahul Mehta | {{2}} 9876543210 | {{3}} Phone consultation | {{4}} Thu, 10 Dec 2026 | {{5}} 8:35 PM (20 min) | {{6}} NS-P1210-02 | {{7}} 500 | {{8}} 434512345678

=== Template 3 ===
Name: appointment_cancelled_patient
Header: (none)
Body:
Hello {{1}},

Your appointment {{2}} on {{3}} at {{4}} with Dr. Nirupama Sharma has been cancelled by the clinic.

Please reply on this chat to choose a refund or book another slot.
Footer: (none)
Samples: {{1}} Rahul Mehta | {{2}} NS-C1210-03 | {{3}} Thu, 10 Dec 2026 | {{4}} 7:20 PM

After submitting all 3: open the Template Messages list and tell me the status of each (Pending / Approved / Rejected + reason).

=== Part 2 (only for templates showing APPROVED) ===
Go to Campaigns → "+ Launch" → "API Campaign". For each approved template create one API campaign:
- Campaign name = exactly the template name (appointment_confirmed_patient, new_appointment_doctor, appointment_cancelled_patient)
- Select that template; leave variables as dynamic/API-filled; no media; set the campaign Live.
Then tell me which campaigns are Live.

Do not copy or show the API key anywhere. I'll handle the key myself.
