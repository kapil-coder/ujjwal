# WhatsApp templates – Dr Nirupama Sharma clinic (v0.1)

Sent through **AiSensy** (Meta WhatsApp Business API).
Create each template in AiSensy → *Manage → Template Messages → New*, submit it to Meta for approval, then create an **API campaign** for it under *Campaigns → Launch → API Campaign*.

| # | Template name | Category | Language | Sent to | When |
|---|---|---|---|---|---|
| 1 | `appointment_confirmed_patient` | Utility | English | Patient | Booking confirmed |
| 2 | `new_appointment_doctor` | Utility | English | Dr Nirupama (+91 99112 25448) | Booking confirmed |
| 3 | `appointment_cancelled_patient` | Utility | English | Patient | Doctor cancels a booking |

Meta rules followed: utility only (no promotion), body does not start or end with a variable, no two variables side by side, sample values given.

---

## 1. `appointment_confirmed_patient`

**Header (text):** Appointment confirmed

**Body:**
```
Hello {{1}},

Your appointment with Dr. Nirupama Sharma is confirmed.

Token: {{2}}
Type: {{3}}
Date: {{4}}
Time: {{5}}
Fee paid: Rs. {{6}}

Note: {{7}}

Please reply on this chat if you need to change your appointment.
```

**Footer:** Dr. Nirupama Sharma · Evening Clinic

**Sample values (for Meta review):**
| Var | Meaning | Sample |
|---|---|---|
| {{1}} | Patient name | Rahul Mehta |
| {{2}} | Token | NS-C1210-03 |
| {{3}} | Consultation type | In-clinic visit |
| {{4}} | Date | Thu, 10 Dec 2026 |
| {{5}} | Time | 7:20 PM (25 min) |
| {{6}} | Amount paid | 800 |
| {{7}} | Instruction | Please arrive 10 minutes early. |

`{{7}}` text by type:
- In-clinic: *Please arrive 10 minutes early. Clinic address will be shared on this chat.*
- Phone: *The doctor will call you on this number at the slot time. Keep your reports handy.*

---

## 2. `new_appointment_doctor`

**Header (text):** New appointment booked

**Body:**
```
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
```

**Sample values:** Rahul Mehta · 9876543210 · Phone consultation · Thu, 10 Dec 2026 · 8:35 PM (20 min) · NS-P1210-02 · 500 · 434512345678 (or "not given")

---

## 3. `appointment_cancelled_patient`

**Body:**
```
Hello {{1}},

Your appointment {{2}} on {{3}} at {{4}} with Dr. Nirupama Sharma has been cancelled by the clinic.

Please reply on this chat to choose a refund or book another slot.
```

**Sample values:** Rahul Mehta · NS-C1210-03 · Thu, 10 Dec 2026 · 7:20 PM

---

## How v1.0 sends them (Supabase → AiSensy)

- After the booking is saved, a Supabase Edge Function calls AiSensy:
```
POST https://backend.aisensy.com/campaign/t1/api/v2
{
  "apiKey": "<stored as Supabase secret AISENSY_API_KEY>",
  "campaignName": "appointment_confirmed_patient",
  "destination": "91XXXXXXXXXX",
  "userName": "Rahul Mehta",
  "templateParams": ["Rahul Mehta","NS-C1210-03","In-clinic visit","Thu, 10 Dec 2026","7:20 PM (25 min)","800","Please arrive 10 minutes early. ..."],
  "source": "dr-nirupama-booking"
}
```
- The API key stays on the server and never appears in the web page.
- Message sent only if the patient left the WhatsApp opt-in box ticked (Meta rule).
- Cost: Meta charges per utility message (roughly ₹0.12–0.15 each in India); it comes out of the AiSensy wallet. Check the current rate in AiSensy.

## Needed from you

1. Create the 3 templates in AiSensy and submit them; approval usually takes minutes to a day.
2. Create one API campaign per approved template, with the same names as above.
3. Paste the AiSensy API key yourself in Supabase → Edge Functions → Secrets as `AISENSY_API_KEY` (don't send it in chat).
