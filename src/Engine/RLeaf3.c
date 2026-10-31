#include "RLeaf3.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

void RShortRefRelease(RShortRef **slot)
{
    RShortRef *r = *slot;
    if (r && --r->count == 0) {
        if (r->data) free(r->data);
        free(r);
        *slot = NULL;
    }
}

int RParseFloatTuple(RFloatTuple *out, const char *text)
{
    if (text) {
        float a = 0, b = 1, c = 1;
        unsigned n = 1;
        if (sscanf(text, "%f,%f,%u,%f,", &a, &b, &n, &c) == 4) {
            out->a = a; out->b = b; out->n = (uint16_t)n; out->c = c;
        }
    }
    return 0;
}

static int hasVelocity(const RVelocity *v) { return v->vx != 0.0f || v->vx != v->vx || v->vy != 0.0f; }

void RVelocityLimitSqrt(RVelocity *v)
{
    if (!hasVelocity(v)) return;
    float speed = sqrtf(v->vx * v->vx + v->vy * v->vy);
    v->angle = atan2f(v->vy, v->vx);
    speed = sqrtf(speed * v->max);
    v->speed = speed;
    if (speed < v->max) { v->vx = cosf(v->angle) * speed; v->vy = speed * sinf(v->angle); }
}

void RVelocityLimitSquare(RVelocity *v)
{
    if (!hasVelocity(v)) return;
    float speed = sqrtf(v->vx * v->vx + v->vy * v->vy);
    v->speed = speed;
    v->angle = atan2f(v->vy, v->vx);
    if (speed < v->max) {
        speed = speed * speed / v->max;
        v->speed = speed;
        v->vx = cosf(v->angle) * speed; v->vy = speed * sinf(v->angle);
    }
}

void RVelocityTurn(RVelocity *v, int16_t n, int16_t cw)
{
    if (!hasVelocity(v)) return;
    float speed = sqrtf(v->vx * v->vx + v->vy * v->vy);
    v->speed = speed;
    float angle = atan2f(v->vy, v->vx);
    float turn = ((sqrtf(speed * v->max) / speed) * 3.1415927f) / (6.0f / (float)n);
    v->angle = cw == 0 ? turn + angle : angle - turn;
    v->vx = cosf(v->angle) * v->speed; v->vy = v->speed * sinf(v->angle);
}

uint8_t RToggleFlag(uint8_t *flag, int16_t command, void (*changed)(void *ctx), void *ctx)
{
    uint8_t before = *flag;
    if (command == 0) *flag = 0;
    else if ((uint16_t)(command + 2) < 2) *flag = before == 0;
    else return *flag ? 0x81 : 0;
    if (*flag != before && changed) changed(ctx);
    return *flag ? 0x81 : 0;
}

uint32_t *RMedianOf3(uint32_t *a, uint32_t *b, uint32_t *c, RLessValue less)
{
    if (!less(*a, *b)) {
        if (less(*a, *c)) return a;
        return less(*b, *c) ? c : b;
    }
    if (less(*b, *c)) return b;
    return less(*a, *c) ? c : a;
}

void RSendCodeEvent(uint32_t code, void (*send)(void *ctx, const RCodeEvent *ev), void *ctx)
{
    RCodeEvent ev;
    memset(&ev, 0, sizeof ev);
    ev.minus1 = -1; ev.code = code; ev.codeEnd = code;
    send(ctx, &ev);
}

int RPointInRect16(const RRect16 *r, const int16_t pt[2])
{
    return r->top <= pt[0] && pt[0] < r->bottom && r->left <= pt[1] && pt[1] < r->right;
}

int16_t RTwoButtonsHit(const RTwoButtons *c, const int16_t pt[2], void (*select)(void *, int16_t, int16_t), void (*refresh)(void *), void *ctx)
{
    if (!c->enabled) return 0;
    if (RPointInRect16(c->first, pt)) return 4;
    if (RPointInRect16(c->second, pt)) {
        select(ctx, 1, c->mode == 0 ? 3 : 2);
        refresh(ctx);
        return 5;
    }
    return 0;
}

uint16_t RBoxCtlHit(const RBoxCtl *c, const int16_t pt[2], uint16_t (*fallback)(void *, const int16_t[2]), void *ctx)
{
    if (c->idx == -1) return 0;
    int open = c->flagA == 0 || c->flagB != 0;
    if (open) {
        if (c->has && (c->ownerShow == 0 || !(open || c->ownerKind == 2))) return 0;
    } else {
        if (!c->has) return 0;
        if (c->ownerShow == 0 || c->ownerKind != 2) return 0;
    }
    if (c->box.top == 0 && c->box.bottom == 0 && c->box.left == 0 && c->box.right == 0) return fallback(ctx, pt);
    if (c->box.top <= pt[0] && pt[0] < c->box.bottom && c->box.left <= pt[1]) return pt[1] < c->box.right;
    return 0;
}

int RBroadcast(int mode, const RChildList *primary, const RChildList *alt, void (*visit)(void *, void *), void *ctx)
{
    const RChildList *l = mode == 0 ? primary : alt;
    if (l && l->items)
        for (int16_t i = 0; i < l->count; i++)
            if (l->items[i]) visit(ctx, l->items[i]);
    return 1;
}
