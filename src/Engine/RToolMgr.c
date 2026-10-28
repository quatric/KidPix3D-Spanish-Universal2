#include "RToolMgr.h"
#include <stddef.h>

void RToolMgr_HandleMessage(RToolMgr *m, const RMessage *msg)
{
    switch (msg->code) {
        case kMsgChange: {
            const int32_t *s = msg->data;
            for (int i = 0; i < 5; i++) m->settings[i] = s[i];
            return;
        }
        case kMsgBorn:
            m->releaseTool(m);
            m->tool = (RTool *)msg->data;
            return;
        case kMsgKild:
            m->releaseTool(m);
            return;
        case kMsgAccount:
        case kMsgActivate:
            if (!m->active) {
                m->active = 1;
                if (m->pageActive) *m->pageActive = 1;
            }
            return;
        case kMsgToolClick:
            if (m->tool) m->tool->click(m->tool, msg);
            return;
        case kMsgToolUnclick:
            if (m->tool) m->tool->unclick(m->tool, msg);
            return;
        case kMsgToolFirst: {
            // The handler asks the tool for its rect, invalidates it, then asks again and refreshes: the
            // original calls through the tool without a null check here.
            const int32_t *r = m->tool->rect(m->tool);
            m->invalidate(m, 0, r, 0, 0);
            m->refresh(m, 0, m->tool->rect(m->tool));
            return;
        }
        case kMsgDeactivate:
        case kMsgDeactivate2:
            if (m->active) {
                if (m->hasStroke)
                    m->refresh(m, 0, NULL);   // the page's own rect in the original (FUN_0000f212)
                m->active = 0;
                if (m->pageActive) *m->pageActive = 0;
            }
            return;
        default:
            return;
    }
}
