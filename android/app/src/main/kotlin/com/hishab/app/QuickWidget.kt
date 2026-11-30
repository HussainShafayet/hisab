package com.hishab.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

/// The home screen widget: Expense, Income and Accounts, one tap each. The
/// links are the ones of the long press shortcuts (res/xml/shortcuts.xml), so
/// the app lock covers them too. Nothing of the records is shown on it.
class QuickWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val views = RemoteViews(context.packageName, R.layout.quick_widget)
        views.setOnClickPendingIntent(R.id.widget_expense, open(context, 1, "/add?type=expense"))
        views.setOnClickPendingIntent(R.id.widget_income, open(context, 2, "/add?type=income"))
        views.setOnClickPendingIntent(R.id.widget_accounts, open(context, 3, "/more/accounts"))
        for (id in ids) manager.updateAppWidget(id, views)
    }

    private fun open(context: Context, request: Int, path: String): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            data = Uri.parse("hishab://app$path")
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
        }
        return PendingIntent.getActivity(
            context,
            request,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
