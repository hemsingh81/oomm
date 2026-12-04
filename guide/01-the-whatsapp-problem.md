# Chapter 1 · The WhatsApp Problem

*Flow: the business requirement and the problem statement · Roles: CEO (sponsor), product owner, tech lead,
business analyst · No code, no work item yet*

---

### Monday 4 January 2027, 9:40 am · Parijat Technologies, Sector 62, Noida

Rakesh Srivastava, office admin at Parijat Technologies, has 47 unread messages in a WhatsApp group called
**"LUNCH ORDERS 🍱 (only orders pls)"**.

> *Rajma chawal for me + 1 extra roti*
> *Same as yesterday*
> *Rakesh ji what was yesterday?*
> *Paneer, no onion. Navratri ended but I'm continuing 🙏*
> *Can I change my order?*
> *Is the special thali ₹320 allowed? Finance said ₹250 max??*
> *Sorry late — dal makhani*

He copies each message into a spreadsheet, counts 112 lunches, works out who went over the company's
₹250 limit, and places the order on DabbaDost's website at 10:31. That is one minute after the 10:30
cut-off. The website accepts it anyway, because nobody ever built the cut-off for bulk orders. The Noida
kitchen makes 112 extra lunches in a panic.

At the end of the month, Mrs. Sunita Rastogi in finance receives 2,240 individual payment receipts and asks
Rakesh, for the third month running, why lunch can't come on one invoice like everything else.

At 9:52 Rakesh sends DabbaDost an email with the subject line *"We need to talk."*

---

### Monday 4 January 2027, 10:30 am · DabbaDost HQ, Gomti Nagar, Lucknow · The founder's cabin

Suresh Bansal reads the email aloud to three people and a plate of samosas.

**Suresh:** "Parijat is 9% of our revenue. Their admin spends forty-five minutes every morning on WhatsApp
collecting orders. Their finance team wants one invoice. And Rakesh says, very politely, that a competitor
in Sector 18 already does 'team ordering'. Kavita, I want this fixed. Not a patch, a product."

**Kavita Sharma** (Product Owner) has already opened her notebook to a clean page.

**Kavita:** "Before we fix it, can we agree what 'fixed' means? If we build team ordering and Rakesh still
spends thirty minutes a day, we've built the wrong thing."

**Vikram Malhotra** (Tech Lead) puts down his samosa.

**Vikram:** "And before anyone says 'just add a group cart', we have one payment flow, one invoice per
order, and no idea which customers belong to which company. This touches payments, billing and
accounts. Whatever we decide today, write it down, or in three weeks we'll be arguing about what we decided."

**Neha Agarwal** (Business Analyst) is already writing.

**Neha:** "Three questions. Who places the order: the admin, or each employee? Who pays: the company, the
employee, or both? And what happens if the admin is on leave?"

Vikram slides a five-rupee coin across the table towards the jar marked *"Admin on leave?"*. Everybody
laughs, and nobody disagrees.

---

### 11:15 am · The problem statement

They spend forty-five minutes on the glass wall. Kavita types it up afterwards, and it becomes the opening
of everything that follows.

> ## Business requirement: Team Lunch
>
> **Who has the problem.** Office admins at corporate customers who order lunch for a team every weekday;
> their employees, who choose what they eat; and their finance teams, who pay.
>
> **The problem today.**
> 1. Admins collect orders by hand (WhatsApp, spreadsheets): about **45 minutes a day** at Parijat.
> 2. Company lunch budgets are enforced by the admin's arithmetic, so they're overrun or argued over.
> 3. Each employee's lunch is a separate payment: about **2,240 receipts a month** for one customer, and no
>    single GST invoice.
> 4. Late bulk orders slip past the 10:30 am cut-off and overload the kitchen.
>
> **Why it matters to DabbaDost.** Corporate customers are 60% of orders. Our two largest (9% and 6% of
> revenue) have said they'll move to a competitor that offers team ordering.
>
> **What success looks like (90 days after launch).**
> - 40 corporate accounts ordering through Team Lunch.
> - 25% of weekday orders placed as team orders.
> - An admin spends 5 minutes or less a day on lunch.
> - Zero orders accepted after the cut-off.
>
> **Out of scope for now.** Non-vegetarian menus (we don't cook them), salary deductions, and integration
> with customers' expense systems.

**Suresh:** "Good. When can we have it?"

**Kavita:** "Ask me on Thursday. First I want to know whether this is one feature or five, and whether it's
worth doing at all compared with what else we could build."

**Suresh** (to Vikram): "Is she always like this?"

**Vikram:** "Yes. That's why we hired her."

---

### 4:30 pm · Vikram's desk

Vikram stays late. He has been reading about Oomm, a set of files you add to a repository so that every AI
coding assistant on a team follows the same process. That matters at DabbaDost: there are seven people,
five different assistants, and decisions scattered across three chat apps and one whiteboard.

He writes on a sticky note and puts it on his monitor:

> *Tomorrow: install Oomm. Team Lunch goes through it from day one.*

---

## Behind the scenes

| What happened | Why it matters |
|---------------|----------------|
| The team wrote a **business requirement** before anyone proposed a solution | Every later stage (discovery, PRD, spec, outcome) traces back to this statement. Chapter 14 measures the team against these exact numbers |
| Success was stated as **measurable targets** with a time frame | Oomm's discovery stage asks for success metrics, and the outcome stage measures them. Vague goals can't be measured |
| **Out of scope** was written down | It saves a dozen "can we also…" conversations later |
| Nothing has gone into the repository yet | That's fine. In Chapter 3 the problem statement becomes the first work item (an *initiative*), and nothing in this meeting is lost: Kavita's notes become the discovery document |

**Lesson of the chapter:** start with the problem, who has it, and how you'll know it's solved. Oomm's
first stage for a business idea (discovery) asks exactly these questions. A team that has already answered
them gets through it in a day.

Next: [Chapter 2 · Setting the Table](02-setting-the-table.md)
